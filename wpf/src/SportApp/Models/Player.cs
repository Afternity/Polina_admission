using System.ComponentModel.DataAnnotations;

namespace SportApp.Models;

public partial class Player
{
    public int Id { get; set; }

    [Required, MaxLength(50)]
    public string Name { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string Position { get; set; } = string.Empty;

    [Range(1, 100)]
    public int Age { get; set; }

    public int TeamId { get; set; }
    public Team? Team { get; set; }

    [MaxLength(260)]
    public string? Photo { get; set; }
}
