using System;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Text.RegularExpressions;
using System.Security.Cryptography;

namespace ObuvStore
{
    static class Db
    {
        static readonly string Server = File.ReadAllText("server.txt").Trim();
        static SqlConnection Open(string catalog = "ObuvStoreDB")
        {
            var settings = new SqlConnectionStringBuilder
            {
                DataSource = Server, InitialCatalog = catalog, IntegratedSecurity = true,
                ConnectTimeout = 30
            };
            var connection = new SqlConnection(settings.ConnectionString);
            connection.Open();
            return connection;
        }

        public static void Initialize()
        {
            using (var c = Open("master"))
            {
                if (new SqlCommand("SELECT OBJECT_ID('ObuvStoreDB.dbo.Products','U')", c).ExecuteScalar() != DBNull.Value)
                    return;
                foreach (string batch in Regex.Split(File.ReadAllText("Database.sql"), @"(?m)^GO\s*$"))
                    using (var command = new SqlCommand(batch, c))
                        command.ExecuteNonQuery();
            }
        }

        static SqlCommand Command(SqlConnection c, SqlTransaction tx, string sql, object[] values)
        {
            var cmd = new SqlCommand(sql, c, tx);
            for (int i = 0; i < values.Length; i++)
                cmd.Parameters.AddWithValue("@p" + i, values[i] ?? DBNull.Value);
            return cmd;
        }

        public static DataTable Read(string sql, params object[] values)
        {
            using (var c = Open())
            using (var cmd = Command(c, null, sql, values))
            using (var reader = cmd.ExecuteReader())
            {
                var table = new DataTable();
                table.Load(reader);
                return table;
            }
        }

        public static DataRow Login(string email, string password)
        {
            var users = Read("SELECT * FROM dbo.Accounts WHERE Email=@p0", email);
            if (users.Rows.Count == 0) return null;
            var user = users.Rows[0];
            using (var hash = new Rfc2898DeriveBytes(password, (byte[])user["Salt"], 120000, HashAlgorithmName.SHA256))
            {
                var digest = hash.GetBytes(32);
                var stored = (byte[])user["Digest"];
                int difference = 0;
                for (int i = 0; i < digest.Length; i++) difference |= digest[i] ^ stored[i];
                return difference == 0 ? user : null;
            }
        }

        public delegate object Execute(string sql, params object[] values);

        public static void Write(Action<Execute> operation)
        {
            using (var c = Open())
            using (var tx = c.BeginTransaction())
            {
                operation((sql, values) =>
                {
                    using (var cmd = Command(c, tx, sql, values))
                        return cmd.ExecuteScalar();
                });
                tx.Commit();
            }
        }
    }
}
