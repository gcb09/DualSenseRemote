// Simple icon to PNG converter
using System.Drawing;

var icon = new Icon("../dualsense.ico");
var bmp = icon.ToBitmap();
bmp.Save("../dualsense.png", System.Drawing.Imaging.ImageFormat.Png);
Console.WriteLine($"Converted: {bmp.Size}");