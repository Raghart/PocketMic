using System.Speech.AudioFormat;
using System.Speech.Synthesis;
using System.Text;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;

namespace Receptor;

internal static class Program
{
    private const string DefaultText = "Prueba de audio del receptor en C#.";
    private const int SampleWidthBytes = 2;

    // SAPI no admite cualquier frecuencia: nos limitamos a las habituales.
    private static readonly int[] SpeechSampleRates = [48000, 44100];

    private static int Main(string[] args)
    {
        ConfigureConsole();

        if (!OperatingSystem.IsWindows())
        {
            Console.Error.WriteLine(
                "Este receptor usa las APIs de audio de Windows y no puede ejecutarse en Linux/WSL.");
            Console.Error.WriteLine("Desde WSL usa: receptor/run-from-wsl.sh --check");
            return 2;
        }

        try
        {
            Options options = Options.Parse(args);

            if (options.ShowHelp)
            {
                PrintHelp();
                return 0;
            }

            if (options.ListDevices)
            {
                ListOutputDevices();
                return 0;
            }

            return options.Play ? PlayText(options) : CheckDependencies();
        }
        catch (Exception error) when (error is not OutOfMemoryException)
        {
            Console.Error.WriteLine($"Error: {error.Message}");
            return 1;
        }
    }

    private static int CheckDependencies()
    {
        bool allOk = true;

        Console.WriteLine($"Runtime: .NET {Environment.Version} ({Environment.OSVersion})");
        Console.WriteLine();

        // NAudio: enumeración de salidas y lectura/escritura de WAV.
        IReadOnlyList<WaveOutCapabilities> devices = GetOutputDevices();
        if (devices.Count == 0)
        {
            PrintFail("NAudio: no se encontraron dispositivos de salida.");
            allOk = false;
        }
        else
        {
            PrintOk($"NAudio {typeof(WaveOut).Assembly.GetName().Version}: {devices.Count} salida(s) detectada(s).");
        }

        int? cable = FindCableOutputDevice();
        if (cable is null)
        {
            PrintWarn("VB-CABLE no detectado. Instálalo para probar el enrutamiento hacia Handy.");
        }
        else
        {
            PrintOk($"VB-CABLE: {GetDeviceName(cable.Value)} (índice {cable.Value}).");
        }

        // System.Speech: voces SAPI y síntesis a WAV en memoria.
        using SpeechSynthesizer synthesizer = new();
        List<InstalledVoice> voices = synthesizer
            .GetInstalledVoices()
            .Where(voice => voice.Enabled)
            .ToList();

        if (voices.Count == 0)
        {
            PrintFail("System.Speech: no hay voces instaladas.");
            allOk = false;
        }
        else
        {
            PrintOk($"System.Speech: {voices.Count} voz(es) disponible(s) " +
                    $"({string.Join(", ", voices.Select(voice => voice.VoiceInfo.Name))}).");
        }

        try
        {
            using MemoryStream wav = SynthesizeWav("Verificación del receptor.", SpeechSampleRates[0]);
            using WaveFileReader reader = new(wav);
            WaveFormat format = reader.WaveFormat;

            if (format.Encoding != WaveFormatEncoding.Pcm
                || format.BitsPerSample != SampleWidthBytes * 8
                || format.Channels != 1)
            {
                throw new InvalidOperationException(
                    $"formato inesperado: {format.Encoding}, {format.BitsPerSample} bits, " +
                    $"{format.Channels} canal(es).");
            }

            PrintOk($"Síntesis + NAudio: WAV PCM de {format.SampleRate} Hz, " +
                    $"{format.BitsPerSample} bits, {reader.TotalTime.TotalSeconds:0.0} s.");
        }
        catch (Exception error)
        {
            PrintFail($"Síntesis de voz: {error.Message}");
            allOk = false;
        }

        Console.WriteLine();
        if (allOk)
        {
            Console.WriteLine("Verificación completada. Prueba la reproducción con: --play");
            if (cable is not null)
            {
                Console.WriteLine("Por defecto se reproducirá en VB-CABLE; usa --device para cambiarlo.");
            }

            return 0;
        }

        Console.Error.WriteLine("La verificación encontró problemas.");
        return 1;
    }

    private static int PlayText(Options options)
    {
        int device = ResolveOutputDevice(options.Device);
        WaveOutCapabilities capabilities = WaveOut.GetCapabilities(device);
        (int sampleRate, int channels) = PickPlaybackFormat(capabilities);

        Console.WriteLine($"Salida: {capabilities.ProductName} (índice {device})");
        Console.WriteLine($"Formato: {sampleRate} Hz, {channels} canal(es)");

        using MemoryStream wav = SynthesizeWav(options.Text, sampleRate);
        PlayWav(wav, device, channels);

        Console.WriteLine("Reproducido.");
        return 0;
    }

    private static void PlayWav(Stream wavStream, int device, int targetChannels)
    {
        wavStream.Position = 0;

        using WaveFileReader reader = new(wavStream);
        ISampleProvider samples = reader.ToSampleProvider();

        if (reader.WaveFormat.Channels == 1 && targetChannels == 2)
        {
            samples = new MonoToStereoSampleProvider(samples);
        }
        else if (reader.WaveFormat.Channels == 2 && targetChannels == 1)
        {
            samples = new StereoToMonoSampleProvider(samples);
        }

        using WaveOutEvent output = new() { DeviceNumber = device };
        using ManualResetEventSlim stopped = new(false);
        Exception? playbackError = null;

        output.PlaybackStopped += (_, eventArgs) =>
        {
            playbackError = eventArgs.Exception;
            stopped.Set();
        };

        output.Init(new SampleToWaveProvider16(samples));
        output.Play();

        TimeSpan timeout = reader.TotalTime + TimeSpan.FromSeconds(5);
        if (!stopped.Wait(timeout))
        {
            output.Stop();
            throw new TimeoutException($"la reproducción no terminó en {timeout.TotalSeconds:0} s.");
        }

        if (playbackError is not null)
        {
            throw new InvalidOperationException($"la reproducción falló: {playbackError.Message}");
        }
    }

    private static MemoryStream SynthesizeWav(string text, int sampleRate)
    {
        SpeechAudioFormatInfo format = new(
            sampleRate,
            AudioBitsPerSample.Sixteen,
            AudioChannel.Mono);

        // SetOutputToAudioStream no escribe cabecera WAV; usar un archivo
        // temporal (igual que el prototipo en Python) garantiza un WAV válido.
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

    private static (int SampleRate, int Channels) PickPlaybackFormat(
        WaveOutCapabilities capabilities)
    {
        // Channels suele ser -1 en algunos drivers; asumimos estero en ese caso.
        int preferredChannels = capabilities.Channels == 1 ? 1 : 2;
        (int SampleRate, int Channels)[] candidates = preferredChannels == 2
            ? [(48000, 2), (44100, 2), (48000, 1), (44100, 1)]
            : [(48000, 1), (44100, 1)];

        foreach ((int rate, int channels) in candidates)
        {
            if (capabilities.SupportsWaveFormat(GetSupportedFormat(rate, channels)))
            {
                return (rate, channels);
            }
        }

        throw new InvalidOperationException(
            $"'{capabilities.ProductName}' no acepta 48000 ni 44100 Hz en PCM de 16 bits.");
    }

    private static SupportedWaveFormat GetSupportedFormat(int sampleRate, int channels)
    {
        return (sampleRate, channels) switch
        {
            (48000, 2) => SupportedWaveFormat.WAVE_FORMAT_48S16,
            (48000, 1) => SupportedWaveFormat.WAVE_FORMAT_48M16,
            (44100, 2) => SupportedWaveFormat.WAVE_FORMAT_44S16,
            (44100, 1) => SupportedWaveFormat.WAVE_FORMAT_44M16,
            _ => throw new ArgumentOutOfRangeException(
                nameof(sampleRate),
                $"formato no soportado: {sampleRate} Hz, {channels} canal(es)."),
        };
    }

    private static int ResolveOutputDevice(string? spec)
    {
        if (spec is null)
        {
            int? cable = FindCableOutputDevice();
            if (cable is null)
            {
                throw new InvalidOperationException(
                    "no encontré 'CABLE Input'. Instala VB-CABLE o usa --list-devices y --device.");
            }

            return cable.Value;
        }

        if (int.TryParse(spec, out int index))
        {
            if (!IsOutputDevice(index))
            {
                throw new InvalidOperationException(
                    $"el dispositivo {index} no es una salida válida. Usa --list-devices.");
            }

            return index;
        }

        for (int i = 0; i < WaveOut.DeviceCount; i++)
        {
            WaveOutCapabilities capabilities = WaveOut.GetCapabilities(i);
            if (capabilities.ProductName.Contains(spec, StringComparison.OrdinalIgnoreCase))
            {
                return i;
            }
        }

        throw new InvalidOperationException(
            $"no encontré una salida que coincida con '{spec}'. Usa --list-devices.");
    }

    private static bool IsOutputDevice(int index)
    {
        return index >= 0 && index < WaveOut.DeviceCount;
    }

    private static IReadOnlyList<WaveOutCapabilities> GetOutputDevices()
    {
        List<WaveOutCapabilities> devices = [];

        for (int i = 0; i < WaveOut.DeviceCount; i++)
        {
            devices.Add(WaveOut.GetCapabilities(i));
        }

        return devices;
    }

    private static int? FindCableOutputDevice()
    {
        for (int i = 0; i < WaveOut.DeviceCount; i++)
        {
            WaveOutCapabilities capabilities = WaveOut.GetCapabilities(i);
            if (LooksLikeCable(capabilities.ProductName))
            {
                return i;
            }
        }

        return null;
    }

    private static string GetDeviceName(int index)
    {
        return WaveOut.GetCapabilities(index).ProductName;
    }

    private static bool LooksLikeCable(string name)
    {
        name = name.ToLowerInvariant();

        return name.Contains("cable input", StringComparison.Ordinal)
            || name.Contains("vb-audio point", StringComparison.Ordinal)
            || (name.Contains("vb-audio", StringComparison.Ordinal)
                && name.Contains("cable", StringComparison.Ordinal));
    }

    private static void ListOutputDevices()
    {
        Console.WriteLine("Dispositivos de salida:");

        int found = 0;
        for (int i = 0; i < WaveOut.DeviceCount; i++)
        {
            WaveOutCapabilities capabilities = WaveOut.GetCapabilities(i);
            found++;

            string marker = LooksLikeCable(capabilities.ProductName) ? " [VB-CABLE]" : "";
            string channels = capabilities.Channels > 0
                ? $"{capabilities.Channels} canales"
                : "canales desconocidos";

            Console.WriteLine($"  {i,3}  {capabilities.ProductName}{marker} ({channels})");
        }

        if (found == 0)
        {
            Console.WriteLine("  (ninguno)");
        }
    }

    private static void PrintHelp()
    {
        Console.WriteLine("Receptor C# para Cellphone Speaker.");
        Console.WriteLine();
        Console.WriteLine("Uso: receptor [--check | --list-devices | --play [--device NOMBRE|ÍNDICE] [--text TEXTO]]");
        Console.WriteLine();
        Console.WriteLine("  (sin opciones), --check   Verifica dependencias, dispositivos y voces.");
        Console.WriteLine("  -l, --list-devices        Lista los dispositivos de salida.");
        Console.WriteLine("  --play                    Sintetiza y reproduce el texto (por defecto en VB-CABLE).");
        Console.WriteLine("  -d, --device NOMBRE|ÍNDICE  Salida a usar con --play.");
        Console.WriteLine("  -t, --text TEXTO          Texto a reproducir con --play.");
        Console.WriteLine("  -h, --help                Muestra esta ayuda.");
    }

    private static void PrintOk(string message) => Console.WriteLine($"[OK]   {message}");

    private static void PrintWarn(string message) => Console.WriteLine($"[WARN] {message}");

    private static void PrintFail(string message) => Console.WriteLine($"[FAIL] {message}");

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

    private sealed record Options(
        bool ListDevices,
        bool Play,
        bool ShowHelp,
        string? Device,
        string Text)
    {
        public static Options Parse(string[] args)
        {
            bool listDevices = false;
            bool play = false;
            bool showHelp = false;
            string? device = null;
            string text = DefaultText;

            for (int i = 0; i < args.Length; i++)
            {
                switch (args[i])
                {
                    case "--check":
                        // Es la acción por defecto.
                        break;

                    case "-l" or "--list-devices":
                        listDevices = true;
                        break;

                    case "--play":
                        play = true;
                        break;

                    case "-h" or "--help":
                        showHelp = true;
                        break;

                    case "-d" or "--device":
                        device = ReadValue(args, ref i, "--device");
                        break;

                    case "-t" or "--text":
                        text = ReadValue(args, ref i, "--text");
                        break;

                    default:
                        throw new ArgumentException(
                            $"opción desconocida: '{args[i]}'. Usa --help.");
                }
            }

            return new Options(listDevices, play, showHelp, device, text);
        }

        private static string ReadValue(string[] args, ref int index, string option)
        {
            if (index + 1 >= args.Length)
            {
                throw new ArgumentException($"falta el valor de {option}.");
            }

            return args[++index];
        }
    }
}
