using System.ComponentModel.DataAnnotations.Schema;
using System.IO;

namespace SportApp.Models;

public partial class Player
{
    private static readonly string PhotoDirectory = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "SportApp",
        "Images");

    public string PhotoPlayerPath
    {
        get
        {
            var fallback = Path.Combine(AppContext.BaseDirectory, "Images", "noPhoto.png");

            if (string.IsNullOrWhiteSpace(Photo))
            {
                return fallback;
            }

            if (Path.IsPathRooted(Photo) && File.Exists(Photo))
            {
                return Photo;
            }

            var fileName = Path.GetFileName(Photo);
            var savedPhoto = Path.Combine(PhotoDirectory, fileName);

            if (File.Exists(savedPhoto))
            {
                return savedPhoto;
            }

            var bundledPhoto = Path.Combine(AppContext.BaseDirectory, "Images", fileName);
            return File.Exists(bundledPhoto) ? bundledPhoto : fallback;
        }
    }

    [NotMapped]
    public string TeamName => Team?.Name ?? string.Empty;

    [NotMapped]
    public string TeamCoach => Team?.Coach ?? string.Empty;

    [NotMapped]
    public double DevAvg { get; set; }

    public static string PhotosPath => PhotoDirectory;
}
