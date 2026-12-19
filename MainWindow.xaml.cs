using System;
using System.IO;
using System.Data;
using System.Linq;
using System.Collections.Generic;
using System.Windows;
using System.Windows.Media.Imaging;
using System.Globalization;

namespace ObuvStore
{
    public partial class MainWindow : Window
    {
        bool manager, administrator, orders, loading;
        List<Card> items = new List<Card>();

        class Card
        {
            public DataRow Row { get; set; }
            public string Title { get; set; }
            public string Description { get; set; }
            public string Footer { get; set; }
            public string Price { get; set; }
            public string OldPrice { get; set; }
            public string Badge { get; set; }
            public string Fill { get; set; } = "White";
            public BitmapImage Picture { get; set; }
            public Visibility ShowPhoto => Picture == null ? Visibility.Collapsed : Visibility.Visible;
            public int Stock { get; set; }
        }

        public MainWindow()
        {
            Directory.SetCurrentDirectory(AppDomain.CurrentDomain.BaseDirectory);
            CultureInfo.CurrentCulture = new CultureInfo("ru-RU");
            InitializeComponent();
            Icon = new BitmapImage(new Uri(Path.GetFullPath("Icon.ico")));
            Logo.Source = LoginLogo.Source = ImageFile("Logo.png");
            Email.Focus();
        }

        static BitmapImage ImageFile(string file)
        {
            string path = Path.Combine("Images", Path.GetFileName(file));
            if (!File.Exists(path)) path = "Images/picture.png";
            return new BitmapImage(new Uri(Path.GetFullPath(path)));
        }

        void Guard(Action action)
        {
            try { action(); }
            catch (Exception ex)
            {
                MessageBox.Show(this, ex.GetBaseException().Message + "\nПроверьте SQL Server и server.txt.",
                    "Ошибка операции", MessageBoxButton.OK, MessageBoxImage.Warning);
            }
            finally { loading = false; }
        }

        void Enter(object sender, RoutedEventArgs e) => Guard(() =>
        {
            Db.Initialize();
            var user = Db.Login(Email.Text.Trim(), Password.Password);
            Password.Clear();
            if (user == null) MessageBox.Show(this, "Проверьте логин и пароль.", "Вход");
            else Start(user["FullName"].ToString(), user["RoleName"].ToString());
        });

        void Guest(object sender, RoutedEventArgs e) => Guard(() =>
        {
            Db.Initialize();
            Start("Гость", "");
        });

        void Start(string name, string role)
        {
            administrator = role == "Администратор";
            manager = administrator || role == "Менеджер";
            Identity.Text = name + "\n" + role;
            Actions.Visibility = manager ? Visibility.Visible : Visibility.Collapsed;
            Admin.Visibility = administrator ? Visibility.Visible : Visibility.Collapsed;
            orders = false;
            loading = true;
            Search.Clear();
            Sort.SelectedIndex = 0;
            Supplier.Items.Clear();
            Supplier.Items.Add("Все поставщики");
            foreach (DataRow r in Db.Read("SELECT Title FROM dbo.Suppliers ORDER BY Title").Rows)
                Supplier.Items.Add(r[0]);
            Supplier.SelectedIndex = 0;
            Reload();
            SignIn.Visibility = Visibility.Collapsed;
            Workspace.Visibility = Visibility.Visible;
            Cards.Focus();
        }

        void Logout(object sender, RoutedEventArgs e)
        {
            Workspace.Visibility = Visibility.Collapsed;
            SignIn.Visibility = Visibility.Visible;
            manager = administrator = orders = false;
            Password.Clear();
            Email.Clear();
            Email.Focus();
            Title = "ООО «Обувь» • Вход";
        }

        void Toggle(object sender, RoutedEventArgs e) => Guard(() =>
        {
            if (!manager) return;
            orders = !orders;
            Reload();
        });

        void Reload()
        {
            items = orders ? LoadOrders() : LoadProducts();
            Heading.Text = orders ? "Заказы" : "Каталог обуви";
            Title = "ООО «Обувь» • " + Heading.Text;
            Switch.Content = orders ? "Товары" : "Заказы";
            Tools.Visibility = orders ? Visibility.Collapsed : Visibility.Visible;
            loading = false;
            Filter(null, null);
        }

        List<Card> LoadProducts()
        {
            var result = new List<Card>();
            var stock = Db.Read("SELECT * FROM dbo.Stock ORDER BY ShoeSize").Rows.Cast<DataRow>()
                .ToLookup(s => (string)s["Article"]);
            foreach (DataRow r in Db.Read("SELECT * FROM dbo.Products ORDER BY Article").Rows)
            {
                var sizes = stock[(string)r["Article"]];
                int quantity = sizes.Sum(s => (int)s["Qty"]);
                int discount = (int)r["Discount"];
                decimal price = (decimal)r["Price"];
                string pairs = string.Join("   •   ", sizes.Select(s => $"{s["ShoeSize"]} — {s["Qty"]} шт."));
                result.Add(new Card
                {
                    Row = r, Picture = ImageFile(r["Photo"].ToString()), Stock = quantity,
                    Title = $"{r["Category"]}  /  {r["Kind"]}    ·    {r["Article"]}",
                    Description = $"{r["Details"]}\nПроизводитель — {r["Brand"]}     Поставщик — {r["Supplier"]}",
                    Footer = $"Размеры {r["MinSize"]}–{r["MaxSize"]}    |    {pairs}\nНа складе  {quantity} {r["Unit"]}",
                    Badge = discount > 0 ? $"−{discount}%" : "",
                    Price = $"{price * (100 - discount) / 100:N2} ₽",
                    OldPrice = discount > 0 ? $"{price:N2} ₽" : "",
                    Fill = discount > 15 ? "#2E8B57" : quantity == 0 ? "#D5EEFF" : "White"
                });
            }
            return result;
        }

        List<Card> LoadOrders()
        {
            var result = new List<Card>();
            var lines = Db.Read("SELECT * FROM dbo.OrderItems ORDER BY Article").Rows.Cast<DataRow>()
                .ToLookup(x => (int)x["OrderId"]);
            foreach (DataRow r in Db.Read(@"SELECT o.*, a.FullName, p.AddressText FROM dbo.Orders o
                JOIN dbo.Accounts a ON a.Id=o.CustomerId JOIN dbo.Points p ON p.Id=o.PointId ORDER BY o.Id DESC").Rows)
            {
                var list = lines[(int)r["Id"]];
                string date = r.IsNull("Ordered") ? "не указана" : ((DateTime)r["Ordered"]).ToShortDateString();
                result.Add(new Card
                {
                    Row = r, Title = $"Заказ № {r["Id"]}    ·    {r["FullName"]}",
                    Description = string.Join("   •   ", list.Select(x => $"{x["Article"]} × {x["Qty"]}")) +
                        $"\n{r["AddressText"]}",
                    Footer = $"Оформление — {date}     Доставка — {r["Delivery"]:dd.MM.yyyy}     Код — {r["PickupCode"]}",
                    Badge = r["StateName"].ToString()
                });
            }
            return result;
        }

        void Filter(object sender, RoutedEventArgs e)
        {
            if (loading || Cards == null) return;
            IEnumerable<Card> view = items;
            if (manager && !orders)
            {
                string query = Search.Text.Trim();
                view = view.Where(x => (Supplier.SelectedIndex <= 0 || Equals(x.Row["Supplier"], Supplier.SelectedItem))
                    && (x.Title + " " + x.Description + " " + x.Footer + " " + x.Price + " " + x.Badge)
                    .IndexOf(query, StringComparison.CurrentCultureIgnoreCase) >= 0);
                if (Sort.SelectedIndex == 1) view = view.OrderBy(x => x.Stock);
                if (Sort.SelectedIndex == 2) view = view.OrderByDescending(x => x.Stock);
            }
            Cards.ItemsSource = view.ToList();
            Count.Text = $"Показано {Cards.Items.Count} из {items.Count}" + (manager && !orders ? "     •     Поиск по тексту карточки" : "");
        }

        void Add(object sender, RoutedEventArgs e) => OpenEditor(null);
        void Edit(object sender, RoutedEventArgs e)
        {
            if (!administrator) return;
            if (Cards.SelectedItem is Card selected) OpenEditor(selected.Row);
            else MessageBox.Show("Выберите запись.");
        }

        void OpenEditor(DataRow row) => Guard(() =>
        {
            if (!administrator) return;
            var editor = new Editor(row, orders) { Owner = this, Icon = Icon };
            if (editor.ShowDialog() == true) Reload();
        });

        void Remove(object sender, RoutedEventArgs e) => Guard(() =>
        {
            if (!administrator) return;
            if (!(Cards.SelectedItem is Card selected)) { MessageBox.Show("Выберите запись."); return; }
            if (MessageBox.Show(this, "Удалить запись?\n" + selected.Title, "Подтверждение",
                MessageBoxButton.YesNo, MessageBoxImage.Warning, MessageBoxResult.No) != MessageBoxResult.Yes) return;
            Db.Write(run =>
            {
                if (orders) run("DELETE dbo.Orders WHERE Id=@p0", selected.Row["Id"]);
                else run(@"IF EXISTS(SELECT 1 FROM dbo.OrderItems WHERE Article=@p0)
                       BEGIN ;THROW 50001,N'Товар входит в заказ. Удаление невозможно.',1; END
                       ELSE DELETE dbo.Products WHERE Article=@p0", selected.Row["Article"]);
            });
            Reload();
        });
    }
}
