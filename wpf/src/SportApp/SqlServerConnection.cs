using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using Microsoft.Data.SqlClient;
using Microsoft.Win32;

namespace ExamInfrastructure;

internal static class SqlServerConnection
{
    private static readonly ConcurrentDictionary<string, string> Servers = new();

    internal static string ForDatabase(string database)
    {
        return Settings(Servers.GetOrAdd(database, FindServer), database, 5).ConnectionString;
    }

    private static SqlConnectionStringBuilder Settings(string server, string database, int timeout) => new()
    {
        DataSource = server,
        InitialCatalog = database,
        IntegratedSecurity = true,
        TrustServerCertificate = true,
        ConnectTimeout = timeout
    };

    private static string FindServer(string database)
    {
        var explicitServer = Environment.GetEnvironmentVariable("ADMISSION_SQL_SERVER");
        if (!string.IsNullOrWhiteSpace(explicitServer))
        {
            return explicitServer.Trim();
        }

        var savedServer = ReadSavedServer();
        var candidates = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (savedServer is not null)
        {
            candidates.Add(savedServer);
            if (CanConnect(savedServer, database) || CanConnect(savedServer, "master")) return savedServer;
        }

        candidates.Add(".");
        candidates.Add(@".\SQLEXPRESS");
        AddRegisteredInstances(candidates);

        string? serverWithCreatePermission = null;
        string? firstReachable = null;
        foreach (var candidate in candidates)
        {
            if (CanConnect(candidate, database))
            {
                return candidate;
            }

            try
            {
                using var connection = new SqlConnection(Settings(candidate, "master", 3).ConnectionString);
                connection.Open();
                firstReachable ??= candidate;
                using var command = connection.CreateCommand();
                command.CommandText = """
                    SELECT CASE WHEN HAS_PERMS_BY_NAME(NULL, NULL, 'CREATE ANY DATABASE') = 1
                                  OR HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CREATE DATABASE') = 1
                                THEN 1 ELSE 0 END;
                    """;
                command.CommandTimeout = 3;
                if (serverWithCreatePermission is null && command.ExecuteScalar() is 1)
                {
                    serverWithCreatePermission = candidate;
                }
            }
            catch (SqlException)
            {
                // Check the next local instance.
            }
        }

        return serverWithCreatePermission ?? firstReachable ??
            throw new InvalidOperationException("Локальный SQL Server недоступен. Запустите start_exam.cmd или проверьте службу SQL Server.");
    }

    private static bool CanConnect(string server, string database)
    {
        try
        {
            using var connection = new SqlConnection(Settings(server, database, 3).ConnectionString);
            connection.Open();
            return true;
        }
        catch (SqlException)
        {
            return false;
        }
    }

    private static string? ReadSavedServer()
    {
        var appName = typeof(SqlServerConnection).Assembly.GetName().Name!;
        var profile = Environment.GetEnvironmentVariable("LOCALAPPDATA") ??
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        var path = Path.Combine(profile, "ExamAdmission", appName, "server.txt");
        try
        {
            var server = File.ReadAllText(path).Trim();
            return server.Length == 0 ? null : server;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            return null;
        }
    }

    private static void AddRegisteredInstances(HashSet<string> candidates)
    {
        if (!OperatingSystem.IsWindows()) return;
        try
        {
            using var key = Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL");
            if (key is null) return;
            foreach (var name in key.GetValueNames())
            {
                if (!name.Equals("MSSQLSERVER", StringComparison.OrdinalIgnoreCase))
                {
                    candidates.Add(@".\" + name);
                }
            }
        }
        catch (Exception ex) when (ex is UnauthorizedAccessException or System.Security.SecurityException)
        {
            // The default and Express instances can still be probed directly.
        }
    }
}
