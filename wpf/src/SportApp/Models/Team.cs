using System.ComponentModel.DataAnnotations;

namespace SportApp.Models;

public class Team
{
    public int Id { get; set; }

    [Required, MaxLength(50)]
    public string Name { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string Coach { get; set; } = string.Empty;

    public List<Player> Players { get; set; } = [];
}
