using System.Speech.AudioFormat;
using System.Speech.Synthesis;
using System.Text;
using NAudio.CoreAudioApi;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;

namespace Receptor;

internal static class Program
{
    // Un poco de silencio ayuda a que Handy detecte el principio y el final.
    private static readonly TimeSpan LeadingSilence = TimeSpan.FromSeconds(0.25);
    private static readonly TimeSpan TrailingSilence = TimeSpan.FromSeconds(0.40);

    private static int Main(string[] args)
    {
        ConfigureConsole();

        if (!OperatingSystem.IsWindows())
        {
            Console.Error.WriteLine(
                "Este receptor usa las APIs de audio de Windows y no puede ejecutarse en Linux/WSL.");
            Console.Error.WriteLine(
                "Desde WSL usa: receptor/run-from-wsl.sh --text \"hola mundo\"");
            return 2;
        }

        if (args.Length != 2 || (args[0] != "-t" && args[0] != "--text"))
        {
            Console.Error.WriteLine("Uso: receptor --text \"hola mundo\"");
            return 2;
        }

        try
        {
            PlayText(args[1]);
            Console.WriteLine("Enviado.");
            return 0;
        }
        catch (Exception error) when (error is not OutOfMemoryException)
        {
            Console.Error.WriteLine($"Error: {error.Message}");
            return 1;
        }
    }

    private static void PlayText(string text)
    {
        // VB-CABLE se expone como endpoint WASAPI, igual que en el prototipo.
        using MMDevice device = FindCableOutputDevice()
            ?? throw new InvalidOperationException(
                "no encontré 'CABLE Input'. Instala VB-CABLE.");

        int sampleRate = PickSampleRate(device);
        Console.WriteLine($"Salida: {device.FriendlyName}");
        Console.WriteLine($"Formato: {sampleRate} Hz, mono");

        using MemoryStream wav = SynthesizeWav(text, sampleRate);
        PlayWav(wav, device);
    }

    private static void PlayWav(Stream wavStream, MMDevice device)
    {
        wavStream.Position = 0;

        using WaveFileReader reader = new(wavStream);
        ISampleProvider samples = new OffsetSampleProvider(reader.ToSampleProvider())
        {
            DelayBy = LeadingSilence,
            LeadOut = TrailingSilence,
        };

        // WASAPI en modo compartido convierte mono a los canales y la
        // frecuencia que use el dispositivo.
        using WasapiOut output = new(device, AudioClientShareMode.Shared, true, 200);
        using ManualResetEventSlim stopped = new(false);
        Exception? playbackError = null;

        output.PlaybackStopped += (_, eventArgs) =>
        {
            playbackError = eventArgs.Exception;
            stopped.Set();
        };

        output.Init(new SampleToWaveProvider16(samples));
        output.Play();

        TimeSpan timeout = reader.TotalTime + LeadingSilence + TrailingSilence
            + TimeSpan.FromSeconds(5);
        if (!stopped.Wait(timeout))
        {
            output.Stop();
            throw new TimeoutException(
                $"la reproducción no terminó en {timeout.TotalSeconds:0} s.");
        }

        if (playbackError is not null)
        {
            throw new InvalidOperationException(
                $"la reproducción falló: {playbackError.Message}");
        }
    }

    private static MMDevice? FindCableOutputDevice()
    {
        using MMDeviceEnumerator devices = new();
        return devices
            .EnumerateAudioEndPoints(DataFlow.Render, DeviceState.Active)
            .FirstOrDefault(device => LooksLikeCable(device.FriendlyName));
    }

    private static int PickSampleRate(MMDevice device)
    {
        int deviceRate = device.AudioClient.MixFormat.SampleRate;
        return Math.Abs(48000 - deviceRate) <= Math.Abs(44100 - deviceRate)
            ? 48000
            : 44100;
    }

    private static MemoryStream SynthesizeWav(string text, int sampleRate)
    {
        SpeechAudioFormatInfo format = new(
            sampleRate,
            AudioBitsPerSample.Sixteen,
            AudioChannel.Mono);

        // System.Speech no escribe cabecera WAV al usar un stream; un archivo
        // temporal garantiza un WAV válido, igual que en el prototipo.
        string path = Path.Combine(
            Path.GetTempPath(),
            $"receptor-{Guid.NewGuid():N}.wav");

        try
        {
            using (SpeechSynthesizer synthesizer = new())
            {
                synthesizer.SetOutputToWaveFile(path, format);
                try
                {
                    synthesizer.Speak(text);
                }
                finally
                {
                    synthesizer.SetOutputToNull();
                }
            }

            byte[] bytes = File.ReadAllBytes(path);
            return new MemoryStream(bytes);
        }
        finally
        {
            File.Delete(path);
        }
    }

    private static bool LooksLikeCable(string name)
    {
        name = name.ToLowerInvariant();

        return name.Contains("cable input", StringComparison.Ordinal)
            || name.Contains("vb-audio point", StringComparison.Ordinal)
            || (name.Contains("vb-audio", StringComparison.Ordinal)
                && name.Contains("cable", StringComparison.Ordinal));
    }

    private static void ConfigureConsole()
    {
        try
        {
            Console.OutputEncoding = Encoding.UTF8;
        }
        catch (IOException)
        {
            // La consola no admite cambiar la codificación; seguimos con la actual.
        }
    }
}
