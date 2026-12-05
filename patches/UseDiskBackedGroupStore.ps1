$ErrorActionPreference = 'Stop'
$path = 'upstream/RVZSharp/RVZSharp/WiaRvzWriter.cs'
$source = [System.IO.File]::ReadAllText($path)

$old = '        var groupData = sink.GroupData;' + [Environment]::NewLine + '        var groupEntries = sink.GroupEntries;'
$new = '        var groupEntries = sink.GroupEntries;'
if (-not $source.Contains($old)) { throw 'Could not locate group-data collection declaration.' }
$source = $source.Replace($old, $new)

$old = @'
        foreach (var data in groupData)
        {
            file.Write(data);
            var padding = (4 - data.Length % 4) % 4;
            if (padding > 0)
            {
                file.Write(new byte[padding]);
            }
        }
'@
$new = '        sink.WriteGroupDataTo(file)' + [Environment]::NewLine + '        '
if (-not $source.Contains($old)) { throw 'Could not locate final group-data write loop.' }
$source = $source.Replace($old, $new)

$source = $source.Replace('    private sealed class GroupSink', '    private sealed class GroupSink : IDisposable')
$old = @'
        public List<byte[]> GroupData { get; } = [];

        public List<GroupEntry> GroupEntries { get; } = [];
'@
$new = @'
        private readonly FileStream _spool;
        private readonly List<(long Offset, int Length)> _groupData = [];

        public List<GroupEntry> GroupEntries { get; } = [];

        public GroupSink(RvzWriteOptions options, bool isWia, CancellationToken cancellationToken)
        {
            _options = options;
            _isWia = isWia;
            _cancellationToken = cancellationToken;
            _maxThreads = options.MaxThreads > 0 ? options.MaxThreads : Environment.ProcessorCount;
            // Keep only a small batch in RAM. Compressed groups are spooled to disk so
            // large Wii images can be converted by 32-bit processes without retaining
            // several gigabytes of output in the managed heap.
            _batchCapacity = Math.Max(1, _maxThreads * 2);
            var tempPath = Path.Combine(Path.GetTempPath(), "rvzsharp-" + Guid.NewGuid().ToString("N") + ".tmp");
            _spool = new FileStream(tempPath, FileMode.CreateNew, FileAccess.ReadWrite,
                FileShare.None, 1024 * 1024, FileOptions.SequentialScan | FileOptions.DeleteOnClose);
        }

        public void WriteGroupDataTo(Stream output)
        {
            _spool.Flush();
            var buffer = new byte[1024 * 1024];
            foreach (var group in _groupData)
            {
                _spool.Position = group.Offset;
                var remaining = group.Length;
                while (remaining > 0)
                {
                    var take = Math.Min(buffer.Length, remaining);
                    var read = _spool.Read(buffer, 0, take);
                    if (read == 0)
                        throw new EndOfStreamException("Temporary RVZ group store ended unexpectedly.");
                    output.Write(buffer, 0, read);
                    remaining -= read;
                }

                var padding = (4 - group.Length % 4) % 4;
                if (padding > 0)
                    output.Write(new byte[padding]);
            }
        }

        public void Dispose() => _spool.Dispose();
'@
if (-not $source.Contains($old)) { throw 'Could not locate GroupSink data properties.' }
$source = $source.Replace($old, $new)

$old = @'
            foreach (var result in results)
            {
                GroupData.Add(result.Stored);
                GroupEntries.Add(result.Entry);
            }
'@
$new = @'
            foreach (var result in results)
            {
                var offset = _spool.Position;
                _spool.Write(result.Stored);
                _groupData.Add((offset, result.Stored.Length));
                GroupEntries.Add(result.Entry);
            }
'@
if (-not $source.Contains($old)) { throw 'Could not locate GroupSink result collection.' }
$source = $source.Replace($old, $new)

[System.IO.File]::WriteAllText($path, $source, [System.Text.UTF8Encoding]::new($false))
Write-Host 'Applied disk-backed RVZ group store.'
