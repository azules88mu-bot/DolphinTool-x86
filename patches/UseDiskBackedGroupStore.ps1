$ErrorActionPreference = 'Stop'
$path = 'upstream/RVZSharp/RVZSharp/WiaRvzWriter.cs'
$source = [System.IO.File]::ReadAllText($path)

function Replace-Exact([string]$old, [string]$new, [string]$description) {
    if (-not $script:source.Contains($old)) { throw "Could not locate: $description" }
    $script:source = $script:source.Replace($old, $new)
}

$old = '        var groupData = sink.GroupData;' + [Environment]::NewLine + '        var groupEntries = sink.GroupEntries;'
Replace-Exact $old '        var groupEntries = sink.GroupEntries;' 'group-data collection declaration'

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
Replace-Exact $old ('        sink.WriteGroupDataTo(file);' + [Environment]::NewLine + '        ') 'final group-data write loop'

Replace-Exact '    private sealed class GroupSink' '    private sealed class GroupSink : IDisposable' 'GroupSink declaration'

$old = '            _batchCapacity = Math.Max(1, _maxThreads * 2);'
$new = $old + [Environment]::NewLine +
'            // Store compressed groups on disk rather than retaining the whole Wii image in RAM.' + [Environment]::NewLine +
'            var tempPath = Path.Combine(Path.GetTempPath(), "rvzsharp-" + Guid.NewGuid().ToString("N") + ".tmp");' + [Environment]::NewLine +
'            _spool = new FileStream(tempPath, FileMode.CreateNew, FileAccess.ReadWrite,' + [Environment]::NewLine +
'                FileShare.None, 1024 * 1024, FileOptions.SequentialScan | FileOptions.DeleteOnClose);'
Replace-Exact $old $new 'GroupSink constructor batch capacity'

$old = @'
        public List<byte[]> GroupData { get; } = [];

        public List<GroupEntry> GroupEntries { get; } = [];
'@
$new = @'
        private readonly FileStream _spool;
        private readonly List<(long Offset, int Length)> _groupData = [];

        public List<GroupEntry> GroupEntries { get; } = [];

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
Replace-Exact $old $new 'GroupSink data properties'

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
Replace-Exact $old $new 'GroupSink result collection'
Replace-Exact '        var sink = new GroupSink(options, isWia, cancellationToken);' '        using var sink = new GroupSink(options, isWia, cancellationToken);' 'GroupSink creation'

[System.IO.File]::WriteAllText($path, $source, [System.Text.UTF8Encoding]::new($false))
Write-Host 'Applied disk-backed RVZ group store.'
