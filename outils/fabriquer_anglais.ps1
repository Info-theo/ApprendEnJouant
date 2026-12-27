# Enregistre les mots anglais de lib/anglais.dart dans assets/anglais,
# avec la voix anglaise de Windows (Microsoft Zira).
Add-Type -AssemblyName System.Speech
$racine = Split-Path $PSScriptRoot
$sortie = Join-Path $racine 'assets\anglais'
New-Item -ItemType Directory -Force $sortie | Out-Null
$source = [IO.File]::ReadAllText((Join-Path $racine 'lib\anglais.dart'))
$carte = $source.Substring(0, $source.IndexOf('};'))
$mots = [regex]::Matches($carte, "': '([a-z ]+)',") | ForEach-Object { $_.Groups[1].Value }

$voix = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voix.SelectVoiceByHints('NotSet', 'NotSet', 0, [Globalization.CultureInfo]'en-US')
if ($voix.Voice.Culture.Name -ne 'en-US') { throw 'Aucune voix anglaise dans Windows.' }
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, 'Sixteen', 'Mono')

# Mots que la voix lirait mal : « bow » (l'arc) se dit comme « go ».
$oShaped = 'bo' + [char]0x028A
$iLong = [char]0x0279 + 'i' + [char]0x02D0 + 'd'
$closeZ = 'klo' + [char]0x028A + 'z'
$speciaux = @{
  'bow'  = "<phoneme alphabet='ipa' ph='$oShaped'>bow</phoneme>"
  'yoyo' = 'yo-yo'
  # Les verbes lire et fermer, pas « read » au passé ni « close » (proche).
  'read'  = "<phoneme alphabet='ipa' ph='$iLong'>read</phoneme>"
  'close' = "<phoneme alphabet='ipa' ph='$closeZ'>close</phoneme>"
}
# Coupe le silence au debut et a la fin, en gardant 60 ms de marge.
function Remove-Silence($chemin) {
  $o = [IO.File]::ReadAllBytes($chemin)
  $d = [Text.Encoding]::ASCII.GetString($o).IndexOf('data') + 8
  $i = $d
  while ($i -lt $o.Length - 2 -and [Math]::Abs([int][BitConverter]::ToInt16($o, $i)) -lt 150) { $i += 2 }
  $j = $o.Length - 2
  while ($j -gt $i -and [Math]::Abs([int][BitConverter]::ToInt16($o, $j)) -lt 150) { $j -= 2 }
  $i = [Math]::Max($d, $i - 1920)
  $j = [Math]::Min($o.Length, $j + 1920)
  $n = $j - $i
  $r = New-Object byte[] ($d + $n)
  [Array]::Copy($o, 0, $r, 0, $d)
  [Array]::Copy($o, $i, $r, $d, $n)
  [BitConverter]::GetBytes([int]($d + $n - 8)).CopyTo($r, 4)
  [BitConverter]::GetBytes([int]$n).CopyTo($r, $d - 4)
  [IO.File]::WriteAllBytes($chemin, $r)
}

foreach ($mot in $mots) {
  $texte = if ($speciaux.ContainsKey($mot)) { $speciaux[$mot] } else { $mot }
  $voix.SetOutputToWaveFile((Join-Path $sortie ($mot.Replace(' ', '_') + '.wav')), $format)
  $voix.SpeakSsml("<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'><prosody rate='slow'>$texte</prosody></speak>")
}
$voix.SetOutputToNull()
Get-ChildItem $sortie -Filter *.wav | ForEach-Object { Remove-Silence $_.FullName }
$voix.Dispose()
"$($mots.Count) mots enregistres"
