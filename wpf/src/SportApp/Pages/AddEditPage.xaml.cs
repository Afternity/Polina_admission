using Microsoft.EntityFrameworkCore;
using Microsoft.Win32;
using SportApp.Models;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media.Imaging;

namespace SportApp.Pages;

public partial class AddEditPage : Page
{
    private readonly int? _playerId;
    private string? _photoFileName;

    public AddEditPage(int? playerId = null)
    {
        InitializeComponent();

        _playerId = playerId;
        Loaded += AddEditPage_OnLoaded;
    }

    private void AddEditPage_OnLoaded(object sender, RoutedEventArgs e)
    {
        using var db = new SportContext();

        TeamBox.SelectedValuePath = nameof(Team.Id);
        TeamBox.ItemsSource = db.Teams
            .OrderBy(team => team.Name)
            .ToList();

        if (_playerId is null)
        {
            PageTitle.Text = "Добавление игрока";
            ShowPhoto(null);
            return;
        }

        var player = db.Players
            .Include(item => item.Team)
            .FirstOrDefault(item => item.Id == _playerId.Value);

        if (player is null)
        {
            MessageBox.Show("Игрок не найден.");
            NavigationService?.GoBack();
            return;
        }

        PageTitle.Text = "Редактирование игрока";
        NameBox.Text = player.Name;
        AgeBox.Text = player.Age.ToString();
        PositionBox.Text = player.Position;
        TeamBox.SelectedValue = player.TeamId;
        _photoFileName = player.Photo;

        ShowPhoto(player.PhotoPlayerPath);
    }

    private void ChoosePhotoButton_OnClick(object sender, RoutedEventArgs e)
    {
        var dialog = new OpenFileDialog
        {
            Filter = "Изображения|*.png;*.jpg;*.jpeg;*.bmp"
        };

        if (dialog.ShowDialog() != true)
        {
            return;
        }

        Directory.CreateDirectory(Player.PhotosPath);

        var extension = Path.GetExtension(dialog.FileName).ToLowerInvariant();
        _photoFileName = $"player_{Guid.NewGuid():N}{extension}";

        var destination = Path.Combine(Player.PhotosPath, _photoFileName);
        File.Copy(dialog.FileName, destination, overwrite: true);

        ShowPhoto(destination);
    }

    private void SaveButton_OnClick(object sender, RoutedEventArgs e)
    {
        var name = NameBox.Text.Trim();
        var position = PositionBox.Text.Trim();

        if (name.Length == 0 || position.Length == 0)
        {
            MessageBox.Show("Заполните ФИО и позицию игрока.");
            return;
        }

        if (!int.TryParse(AgeBox.Text, out var age) || age < 1 || age > 100)
        {
            MessageBox.Show("Возраст должен быть числом от 1 до 100.");
            return;
        }

        if (TeamBox.SelectedItem is not Team team)
        {
            MessageBox.Show("Выберите команду.");
            return;
        }

        using var db = new SportContext();
        Player player;

        if (_playerId is int id)
        {
            var existingPlayer = db.Players
                .FirstOrDefault(item => item.Id == id);

            if (existingPlayer is null)
            {
                MessageBox.Show("Игрок не найден. Обновите список и повторите попытку.");
                return;
            }

            player = existingPlayer;
        }
        else
        {
            player = new Player();
            db.Players.Add(player);
        }

        player.Name = name;
        player.Position = position;
        player.Age = age;
        player.TeamId = team.Id;
        player.Photo = _photoFileName;

        db.SaveChanges();
        NavigationService?.GoBack();
    }

    private void ShowPhoto(string? path)
    {
        var fallback = Path.Combine(
            AppContext.BaseDirectory,
            "Images",
            "noPhoto.png");

        var selected = !string.IsNullOrWhiteSpace(path) && File.Exists(path)
            ? path
            : fallback;

        PlayerPhoto.Source = new BitmapImage(new Uri(selected, UriKind.Absolute));
    }
}
