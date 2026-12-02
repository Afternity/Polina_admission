using System.Windows;
using System.Windows.Navigation;
using SportApp.Pages;

namespace SportApp;

public partial class MainWindow : Window
{
    public MainWindow()
    {
        InitializeComponent();
        Loaded += MainWindow_OnLoaded;
    }

    private void MainWindow_OnLoaded(object sender, RoutedEventArgs e)
    {
        MainFrame.Navigate(new MainPage());
    }

    private void BackButton_OnClick(object sender, RoutedEventArgs e)
    {
        if (MainFrame.CanGoBack)
        {
            MainFrame.GoBack();
        }
    }

    private void MainFrame_OnNavigated(object sender, NavigationEventArgs e)
    {
        BackButton.IsEnabled = MainFrame.CanGoBack;
        BackButton.Opacity = MainFrame.CanGoBack ? 1 : 0.65;
    }
}
