using System;
using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using Microsoft.Win32;

namespace ExamInfrastructure;

internal static class SqlServerConnection
{
    private static readonly Lazy<string> Server = new(FindServer);

    internal static string ForDatabase(string database)
    {
        return new SqlConnectionStringBuilder
        {
            DataSource = Server.Value,
            InitialCatalog = database,
            IntegratedSecurity = true,
            TrustServerCertificate = true,
            ConnectTimeout = 5
        }.ConnectionString;
    }

    private static string FindServer()
    {
        var preferred = Environment.GetEnvironmentVariable("ADMISSION_SQL_SERVER");
        if (!string.IsNullOrWhiteSpace(preferred))
        {
            return preferred;
        }

        var candidates = new List<string> { "." };
        using var key = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL");
        if (key is not null)
        {
            foreach (var name in key.GetValueNames())
            {
                if (!name.Equals("MSSQLSERVER", StringComparison.OrdinalIgnoreCase))
                {
                    candidates.Add(@".\" + name);
                }
            }
        }

        foreach (var candidate in candidates)
        {
            try
            {
                var settings = new SqlConnectionStringBuilder
                {
                    DataSource = candidate,
                    InitialCatalog = "master",
                    IntegratedSecurity = true,
                    TrustServerCertificate = true,
                    ConnectTimeout = 3
                };
                using var connection = new SqlConnection(settings.ConnectionString);
                connection.Open();
                return candidate;
            }
            catch (SqlException)
            {
                // Check the next local instance.
            }
        }

        throw new InvalidOperationException("Локальный SQL Server недоступен. Запустите start_exam.cmd или проверьте службу SQL Server.");
    }
}
