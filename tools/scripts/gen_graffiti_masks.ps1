# Gera máscaras de texto (alpha bruto 512x512, 1 byte por pixel) para as pichações.
# O gen_decals.py aplica tinta, contorno, overspray, escorridos e desgaste.
# Uso: powershell -File tools\scripts\gen_graffiti_masks.ps1 <pasta_saida>
param([string]$Out)
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $Out | Out-Null
$N = 512
# [texto, fonte, estilo, tamanho, rotação]
$tags = @(
	@("KAOS", "Impact", [Drawing.FontStyle]::Regular, 170, -6),
	@("GET OUT", "Ink Free", [Drawing.FontStyle]::Bold, 120, -4),
	@("RIP JT 09", "Segoe Print", [Drawing.FontStyle]::Bold, 82, 3)
)
for ($i = 0; $i -lt $tags.Count; $i++) {
	$t = $tags[$i]
	$bmp = New-Object Drawing.Bitmap $N, $N, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$g = [Drawing.Graphics]::FromImage($bmp)
	$g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
	$g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
	$g.Clear([Drawing.Color]::FromArgb(0, 0, 0, 0))
	$fam = New-Object Drawing.FontFamily $t[1]
	$path = New-Object Drawing.Drawing2D.GraphicsPath
	$fmt = New-Object Drawing.StringFormat
	$fmt.Alignment = [Drawing.StringAlignment]::Center
	$fmt.LineAlignment = [Drawing.StringAlignment]::Center
	$words = $t[0]
	if ($words.Length -gt 6) { $words = $words -replace ' ', "`n" }
	$path.AddString($words, $fam, [int]$t[2], [single]$t[3], (New-Object Drawing.RectangleF 0, 0, $N, $N), $fmt)
	# encaixa no quadro com margem para os escorridos e o overspray
	$b = $path.GetBounds()
	$sc = [Math]::Min(($N * 0.84) / $b.Width, ($N * 0.62) / $b.Height)
	$m = New-Object Drawing.Drawing2D.Matrix
	$m.Translate($N / 2, $N * 0.44)
	$m.Rotate([single]$t[4])
	$m.Scale($sc, $sc)
	$m.Translate(-($b.X + $b.Width / 2), -($b.Y + $b.Height / 2))
	$path.Transform($m)
	$g.FillPath([Drawing.Brushes]::White, $path)
	$g.Dispose()
	$raw = New-Object byte[] ($N * $N)
	for ($y = 0; $y -lt $N; $y++) {
		for ($x = 0; $x -lt $N; $x++) {
			$raw[$y * $N + $x] = $bmp.GetPixel($x, $y).A
		}
	}
	[IO.File]::WriteAllBytes((Join-Path $Out "tag_$i.raw"), $raw)
	$bmp.Dispose()
}
"masks ok"
