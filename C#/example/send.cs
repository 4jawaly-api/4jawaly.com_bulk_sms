using System;
using API_Example;

// Console example. Reference the API_Example assembly and its dependencies.
class Program
{
    static void Main(string[] args)
    {
        if (args.Length != 4 || args[0] != "--send")
        {
            Console.WriteLine("Usage: --send SENDER NUMBER[,NUMBER] MESSAGE");
            return;
        }
        Console.WriteLine(_4jawaly.Send4jawaly(
            Environment.GetEnvironmentVariable("JAWALY_APP_ID"),
            Environment.GetEnvironmentVariable("JAWALY_APP_SECRET"), args[1], args[2], args[3]));
    }
}
