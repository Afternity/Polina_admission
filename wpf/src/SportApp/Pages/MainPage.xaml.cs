using Microsoft.EntityFrameworkCore;
using SportApp.Models;
using System.Windows;
using System.Windows.Controls;

namespace SportApp.Pages;

public partial class MainPage : Page
{
    private List<Player> _players = [];
    private List<Team> _teams = [];

    public MainPage()
    {
        InitializeComponent();
        Loaded += MainPage_OnLoaded;
    }

    private void MainPage_OnLoaded(object sender, RoutedEventArgs e)
    {
        try
        {
            SportContext.InitializeDatabase();
            LoadPlayers();
        }
        catch (Exception ex)
        {
            StatusText.Text = "Не удалось открыть базу SQL Server";

            const string message = "Запустите start_exam.cmd или проверьте службу SQL Server и права доступа к базе.";

            MessageBox.Show(
                $"{StatusText.Text}. {message}\n\n{ex.Message}",
                "Подключение к базе",
                MessageBoxButton.OK,
                MessageBoxImage.Error);
        }
    }

    private void LoadPlayers()
    {
        using var db = new SportContext();

        _teams = db.Teams
            .OrderBy(team => team.Name)
            .ToList();

        _players = db.Players
            .Include(player => player.Team)
            .OrderBy(player => player.Name)
            .ToList();

        TeamFilter.ItemsSource = new[] { "Все команды" }
            .Concat(_teams.Select(team => team.Name))
            .ToList();
        TeamFilter.SelectedIndex = 0;
        StatusText.Text = $"Игроков: {_players.Count}";

        ApplyFilters();
    }

    private void Filters_OnChanged(object sender, RoutedEventArgs e)
    {
        ApplyFilters();
    }

    private void ApplyFilters()
    {
        if (PlayersGrid is null || SearchBox is null || SortBox is null || TeamFilter is null)
        {
            return;
        }

        IEnumerable<Player> result = _players;
        var search = SearchBox.Text.Trim();

        if (search.Length > 0)
        {
            result = result.Where(player =>
                player.Name.Contains(search, StringComparison.CurrentCultureIgnoreCase) ||
                player.Position.Contains(search, StringComparison.CurrentCultureIgnoreCase) ||
                player.TeamName.Contains(search, StringComparison.CurrentCultureIgnoreCase));
        }

        if (TeamFilter.SelectedItem is string teamName && teamName != "Все команды")
        {
            result = result.Where(player => player.TeamName == teamName);
        }

        result = SortBox.SelectedIndex switch
        {
            1 => result.OrderBy(player => player.Age)
                .ThenBy(player => player.Name),
            2 => result.OrderBy(player => player.Position)
                .ThenBy(player => player.Name),
            3 => result.OrderBy(player => player.TeamName)
                .ThenBy(player => player.Name),
            _ => result.OrderBy(player => player.Name)
        };

        PlayersGrid.ItemsSource = result.ToList();
    }

    private void AddButton_OnClick(object sender, RoutedEventArgs e)
    {
        NavigationService?.Navigate(new AddEditPage());
    }

    private void EditButton_OnClick(object sender, RoutedEventArgs e)
    {
        if (PlayersGrid.SelectedItem is not Player player)
        {
            MessageBox.Show("Выберите игрока для редактирования.");
            return;
        }

        NavigationService?.Navigate(new AddEditPage(player.Id));
    }

    private void DeleteButton_OnClick(object sender, RoutedEventArgs e)
    {
        if (PlayersGrid.SelectedItem is not Player player)
        {
            MessageBox.Show("Выберите игрока для удаления.");
            return;
        }

        var answer = MessageBox.Show(
            $"Удалить игрока «{player.Name}»?",
            "Подтверждение",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (answer != MessageBoxResult.Yes)
        {
            return;
        }

        using var db = new SportContext();
        var entity = db.Players.Find(player.Id);

        if (entity is not null)
        {
            db.Players.Remove(entity);
            db.SaveChanges();
        }

        LoadPlayers();
    }

    private void ReportButton_OnClick(object sender, RoutedEventArgs e)
    {
        int? teamId = (PlayersGrid.SelectedItem as Player)?.TeamId;
        NavigationService?.Navigate(new ReportPage(teamId));
    }
}
