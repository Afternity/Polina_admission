using ClosedXML.Excel;
using Microsoft.EntityFrameworkCore;
using Microsoft.Win32;
using SportApp.Models;
using System.Windows;
using System.Windows.Controls;

namespace SportApp.Pages;

public partial class ReportPage : Page
{
    private List<Player> _players = [];

    public ReportPage(int? teamId = null)
    {
        InitializeComponent();
        Loaded += (_, _) => LoadTeams(teamId);
    }

    private void LoadTeams(int? teamId)
    {
        using var db = new SportContext();
        var teams = db.Teams
            .OrderBy(team => team.Name)
            .ToList();

        var options = new List<TeamFilterOption>
        {
            new("Все", null)
        };
        options.AddRange(teams.Select(team => new TeamFilterOption(team.Name, team.Id)));

        TeamBox.SelectedValuePath = nameof(TeamFilterOption.TeamId);
        TeamBox.ItemsSource = options;

        if (teamId is not null)
        {
            TeamBox.SelectedValue = teamId;
        }

        if (TeamBox.SelectedIndex < 0)
        {
            TeamBox.SelectedIndex = 0;
        }

        LoadReport();
    }

    private void TeamBox_OnSelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        LoadReport();
    }

    private void LoadReport()
    {
        if (TeamBox.SelectedItem is not TeamFilterOption selectedOption)
        {
            return;
        }

        using var db = new SportContext();
        var allPlayers = db.Players
            .Include(player => player.Team)
            .ToList();
        var playersToCompare = selectedOption.TeamId is int teamId
            ? allPlayers.Where(player => player.TeamId == teamId).ToList()
            : allPlayers;
        var averageAge = playersToCompare.Count == 0
            ? 0
            : playersToCompare.Average(player => player.Age);

        _players = playersToCompare
            .OrderBy(player => player.Name)
            .ToList();

        foreach (var player in _players)
        {
            player.DevAvg = Math.Round(player.Age - averageAge, 2);
        }

        ReportGrid.ItemsSource = _players;
    }

    private void ExcelButton_OnClick(object sender, RoutedEventArgs e)
    {
        if (TeamBox.SelectedItem is not TeamFilterOption selectedOption)
        {
            MessageBox.Show("Сначала выберите команду.");
            return;
        }

        var dialog = new SaveFileDialog
        {
            Filter = "Книга Excel (*.xlsx)|*.xlsx",
            FileName = $"Отчет_{selectedOption.Name}.xlsx"
        };

        if (dialog.ShowDialog() != true)
        {
            return;
        }

        using var workbook = new XLWorkbook();
        var sheet = workbook.Worksheets.Add("Игроки");

        sheet.Cell(1, 1).Value = "Игрок";
        sheet.Cell(1, 2).Value = "Возраст";
        sheet.Cell(1, 3).Value = "Позиция";
        sheet.Cell(1, 4).Value = "Команда";
        sheet.Cell(1, 5).Value = "Отклонение от среднего возраста";

        for (var index = 0; index < _players.Count; index++)
        {
            var row = index + 2;
            var player = _players[index];

            sheet.Cell(row, 1).Value = player.Name;
            sheet.Cell(row, 2).Value = player.Age;
            sheet.Cell(row, 3).Value = player.Position;
            sheet.Cell(row, 4).Value = player.TeamName;
            sheet.Cell(row, 5).Value = player.DevAvg;
        }

        sheet.Row(1).Style.Font.Bold = true;
        sheet.Columns().AdjustToContents();
        workbook.SaveAs(dialog.FileName);

        MessageBox.Show("Отчет Excel сохранен.");
    }

    private sealed record TeamFilterOption(string Name, int? TeamId);
}
