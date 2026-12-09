// Simple icon to PNG converter
using System.Drawing;

var icon = new Icon("Resources/dualsense.ico");
var bmp = icon.ToBitmap();
bmp.Save("Resources/dualsense.png", System.Drawing.Imaging.ImageFormat.Png);
Console.WriteLine($"Converted: {bmp.Size}");