using System;
using System.IO;
using System.Data;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Collections.Generic;
using Microsoft.Win32;

namespace ObuvStore
{
    sealed class Editor : Window
    {
        readonly DataRow original;
        readonly StackPanel fields = new StackPanel();
        Action save;

        public Editor(DataRow row, bool order)
        {
            original = row;
            Title = (row == null ? "Добавить " : "Изменить ") + (order ? "заказ" : "товар");
            Width = 620;
            Height = Math.Min(800, SystemParameters.WorkArea.Height - 40);
            MinWidth = 480;
            MinHeight = 350;
            WindowStartupLocation = WindowStartupLocation.CenterOwner;
            FontFamily = new System.Windows.Media.FontFamily("Times New Roman");
            FontSize = 17;
            var panel = new DockPanel { Margin = new Thickness(22,12,22,12) };
            Content = panel;
            var title = new TextBlock { Text = Title, FontSize = 28, Margin = new Thickness(0,0,0,10) };
            DockPanel.SetDock(title, Dock.Top);
            panel.Children.Add(title);
            var buttons = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right };
            DockPanel.SetDock(buttons, Dock.Bottom);
            buttons.Children.Add(new Button { Content = "Отмена", IsCancel = true, Background = System.Windows.Media.Brushes.WhiteSmoke });
            buttons.Children.Add(ButtonFor("Сохранить", () =>
            {
                try { save(); DialogResult = true; }
                catch (Exception ex) { MessageBox.Show(this, ex.GetBaseException().Message, "Не удалось сохранить"); }
            }));
            panel.Children.Add(buttons);
            panel.Children.Add(new ScrollViewer { Content = fields, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
            if (order) OrderForm(); else ProductForm();
        }

        Button ButtonFor(string text, Action action)
        {
            var button = new Button { Content = text };
            button.Click += (s,e) => action();
            return button;
        }

        T Field<T>(string label, T input) where T : Control
        {
            fields.Children.Add(new TextBlock { Text = label, Margin = new Thickness(0,9,0,3) });
            fields.Children.Add(input);
            return input;
        }

        TextBox Input(string caption, string key, string initial = "") =>
            Field(caption, new TextBox { Text = original == null ? initial : original[key].ToString() });

        ComboBox Choice(string caption, string key, string table, string query = null)
        {
            var data = Db.Read(query ?? $"SELECT Title AS Id,Title FROM dbo.{table} ORDER BY Title");
            var list = Field(caption, new ComboBox
            {
                ItemsSource = data.DefaultView, DisplayMemberPath = "Title", SelectedValuePath = "Id"
            });
            if (original != null) list.SelectedValue = original[key];
            else list.SelectedIndex = 0;
            return list;
        }

        static int Number(TextBox field, int min, int max, string name)
        {
            if (!int.TryParse(field.Text, out int n) || n < min || n > max)
                throw new Exception($"{name} — целое число от {min} до {max}.");
            return n;
        }

        Func<Dictionary<string,int>> Lines(bool order)
        {
            string[] options = order ? Db.Read("SELECT Article FROM dbo.Products ORDER BY Article")
                .Rows.Cast<DataRow>().Select(r => (string)r[0]).ToArray()
                : Enumerable.Range(1,100).Select(n => n.ToString()).ToArray();
            var container = new StackPanel();
            fields.Children.Add(new TextBlock { Text = order ? "Артикул и количество" : "Размер и остаток",
                Margin = new Thickness(0,15,0,4), FontWeight = FontWeights.Bold });
            fields.Children.Add(container);
            void Append(string key, int amount)
            {
                var line = new StackPanel { Orientation = Orientation.Horizontal };
                var selection = new ComboBox { ItemsSource = options, SelectedItem = key, Width = 180, Margin = new Thickness(4) };
                var quantity = new TextBox { Text = amount.ToString(), Width = 95, Margin = new Thickness(4) };
                line.Children.Add(selection);
                line.Children.Add(quantity);
                line.Children.Add(ButtonFor("Убрать", () => container.Children.Remove(line)));
                container.Children.Add(line);
            }
            if (original == null) Append(null, order ? 1 : 0);
            else
            {
                var lines = order ? Db.Read("SELECT Article,Qty FROM dbo.OrderItems WHERE OrderId=@p0", original["Id"])
                    : Db.Read("SELECT ShoeSize,Qty FROM dbo.Stock WHERE Article=@p0 ORDER BY ShoeSize", original["Article"]);
                foreach (DataRow line in lines.Rows) Append(line[0].ToString(), (int)line[1]);
            }
            fields.Children.Add(ButtonFor(order ? "+ Позиция" : "+ Размер", () => Append(null, order ? 1 : 0)));
            return () =>
            {
                var result = new Dictionary<string,int>();
                foreach (StackPanel line in container.Children)
                {
                    var key = (string)((ComboBox)line.Children[0]).SelectedItem;
                    if (key == null || result.ContainsKey(key)) throw new Exception("Заполните строки без повторов.");
                    result.Add(key, Number((TextBox)line.Children[1], order ? 1 : 0, 1000000, "Количество"));
                }
                if (result.Count == 0) throw new Exception("Добавьте хотя бы одну строку.");
                return result;
            };
        }

        void OrderForm()
        {
            var customer = Choice("Покупатель", "CustomerId", null, "SELECT Id, CONCAT(FullName, N' • ', Email) AS Title FROM dbo.Accounts ORDER BY FullName");
            var point = Choice("Пункт выдачи", "PointId", null, "SELECT Id, AddressText AS Title FROM dbo.Points ORDER BY Id");
            var state = Choice("Статус", "StateName", "Statuses");
            if (original == null) state.SelectedValue = "Новый";
            var date = Field("Дата заказа", new DatePicker { SelectedDate = original == null ? DateTime.Today : original["Ordered"] as DateTime? });
            var delivery = Field("Дата доставки", new DatePicker { SelectedDate = original == null ? DateTime.Today.AddDays(3) : original["Delivery"] as DateTime? });
            var code = Input("Код получения", "PickupCode");
            var read = Lines(true);
            save = () =>
            {
                var lines = read();
                if ((!date.SelectedDate.HasValue && (original == null || !original.IsNull("Ordered"))) ||
                    !delivery.SelectedDate.HasValue || delivery.SelectedDate < date.SelectedDate)
                    throw new Exception("Проверьте даты заказа и доставки.");
                var values = new object[] { date.SelectedDate, delivery.SelectedDate, point.SelectedValue, customer.SelectedValue,
                    Number(code,100,999,"Код"), state.SelectedValue, original?["Id"] };
                Db.Write(run =>
                {
                    object id;
                    if (original == null)
                        id = run("INSERT dbo.Orders OUTPUT INSERTED.Id VALUES(@p0,@p1,@p2,@p3,@p4,@p5)", values);
                    else
                    {
                        id = original["Id"];
                        run(@"UPDATE dbo.Orders SET Ordered=@p0, Delivery=@p1, PointId=@p2, CustomerId=@p3,
                            PickupCode=@p4, StateName=@p5 WHERE Id=@p6", values);
                        run("DELETE dbo.OrderItems WHERE OrderId=@p0", id);
                    }
                    foreach (var pair in lines)
                        run("INSERT dbo.OrderItems VALUES(@p0,@p1,@p2)", id, pair.Key, pair.Value);
                });
            };
        }

        void ProductForm()
        {
            var article = Input("Артикул", "Article");
            article.IsReadOnly = original != null;
            article.MaxLength = 32;
            var kind = Choice("Наименование", "Kind", "Kinds");
            var category = Choice("Категория", "Category", "Categories");
            var unit = Choice("Единица измерения", "Unit", "Units");
            var supplier = Choice("Поставщик", "Supplier", "Suppliers");
            var brand = Choice("Производитель", "Brand", "Brands");
            var price = Input("Цена, ₽", "Price");
            var discount = Input("Скидка, %", "Discount", "0");
            var details = Input("Описание", "Details");
            details.TextWrapping = TextWrapping.Wrap;
            var photo = Input("Фотография", "Photo");
            photo.IsReadOnly = true;
            fields.Children.Add(ButtonFor("Выбрать изображение", () =>
            {
                var dialog = new OpenFileDialog { Filter = "Изображения|*.png;*.jpg;*.jpeg" };
                if (dialog.ShowDialog(this) == true) photo.Text = dialog.FileName;
            }));
            fields.Children.Add(ButtonFor("Без фотографии", photo.Clear));
            var low = Input("Минимальный размер", "MinSize", "36");
            var high = Input("Максимальный размер", "MaxSize", "41");
            var read = Lines(false);
            save = () =>
            {
                string key = article.Text.Trim();
                if (key.Length == 0 || details.Text.Trim().Length == 0) throw new Exception("Заполните артикул и описание.");
                if (!decimal.TryParse(price.Text.Replace('.',','), out decimal amount) || amount < 0 ||
                    amount >= 10000000000m || decimal.Round(amount,2) != amount) throw new Exception("Проверьте цену, допускаются две цифры после запятой.");
                int percent = Number(discount,0,100,"Скидка");
                int min = Number(low,1,100,"Минимальный размер");
                int max = Number(high,min,100,"Максимальный размер");
                var lines = read();
                if (lines.Keys.Any(x => int.Parse(x) < min || int.Parse(x) > max))
                    throw new Exception("Размер выходит за пределы размерного ряда.");
                string file = photo.Text;
                if (Path.IsPathRooted(file))
                {
                    using (var stream = File.OpenRead(file))
                        System.Windows.Media.Imaging.BitmapFrame.Create(stream, System.Windows.Media.Imaging.BitmapCreateOptions.None,
                            System.Windows.Media.Imaging.BitmapCacheOption.OnLoad);
                    file = Guid.NewGuid().ToString("N") + Path.GetExtension(file);
                    File.Copy(photo.Text, Path.Combine("Images", file));
                }
                var values = new object[] { key, kind.SelectedValue, unit.SelectedValue, amount, supplier.SelectedValue,
                    brand.SelectedValue, category.SelectedValue, percent, min, max, details.Text.Trim(), file == "" ? null : file };
                Db.Write(run =>
                {
                    if (original == null)
                        run(@"IF EXISTS(SELECT 1 FROM dbo.Products WHERE Article=@p0)
                            BEGIN ;THROW 50002,N'Артикул уже существует.',1; END
                            ELSE INSERT dbo.Products VALUES(@p0,@p1,@p2,@p3,@p4,@p5,@p6,@p7,@p8,@p9,@p10,@p11)", values);
                    else
                    {
                        run(@"UPDATE dbo.Products SET Kind=@p1,Unit=@p2,Price=@p3,Supplier=@p4,Brand=@p5,
                            Category=@p6,Discount=@p7,MinSize=@p8,MaxSize=@p9,Details=@p10,Photo=@p11 WHERE Article=@p0", values);
                        run("DELETE dbo.Stock WHERE Article=@p0", key);
                    }
                    foreach (var pair in lines)
                        run("INSERT dbo.Stock VALUES(@p0,@p1,@p2)", key, int.Parse(pair.Key), pair.Value);
                });
            };
        }
    }
}
