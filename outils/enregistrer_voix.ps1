# Enregistre dans assets/voix les textes dits par l'application, avec une voix
# de Windows. Ces fichiers servent quand l'appareil n'a pas de voix.
#
#   dart run outils/textes.dart espagnol
#   powershell -ExecutionPolicy Bypass -File outils/enregistrer_voix.ps1 espagnol
#
# Ajouter -Voix Julie pour choisir une voix par son nom.
param(
  [Parameter(Mandatory)][ValidateSet('francais', 'anglais', 'espagnol')][string]$Langue,
  [string]$Voix = ''
)
$ErrorActionPreference = 'Stop'
$racine = Split-Path $PSScriptRoot
$code = @{ francais = 'fr-FR'; anglais = 'en-US'; espagnol = 'es-ES' }[$Langue]
$lignes = [IO.File]::ReadAllLines((Join-Path $racine "build\textes_$Langue.tsv"))
$sortie = Join-Path $racine "assets\voix\$Langue"
$travail = Join-Path $racine "build\voix_$Langue"
foreach ($d in $sortie, $travail) { New-Item -ItemType Directory -Force $d | Out-Null }

# --- Appels Windows asynchrones
Add-Type -AssemblyName System.Speech, System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media.Transcoding, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]
$null = [Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]
function Get-AsTask($type) {
  ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
      $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq $type })[0]
}
$asOperation = Get-AsTask 'IAsyncOperation`1'
$asAction = Get-AsTask 'IAsyncActionWithProgress`1'
function Wait-Operation($op, $type) {
  $tache = $asOperation.MakeGenericMethod($type).Invoke($null, @($op)); $tache.Wait(); $tache.Result
}

# --- Voix : celles des parametres de Windows d'abord, sinon les anciennes
$trouvee = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices |
  Where-Object { $_.Language -eq $code -and $_.DisplayName -like "*$Voix*" } | Select-Object -First 1
if ($trouvee) {
  $synthese = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
  $synthese.Voice = $trouvee
  $nomVoix = $trouvee.DisplayName
} else {
  $ancienne = New-Object System.Speech.Synthesis.SpeechSynthesizer
  $nomVoix = $ancienne.GetInstalledVoices() | ForEach-Object { $_.VoiceInfo } |
    Where-Object { $_.Culture.Name -eq $code -and $_.Name -like "*$Voix*" } | Select-Object -First 1 -ExpandProperty Name
  if (-not $nomVoix) { throw "Aucune voix $code dans Windows : l'ajouter dans Parametres > Heure et langue > Voix." }
  $ancienne.SelectVoice($nomVoix)
  $format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, 'Sixteen', 'Mono')
}
"Voix : $nomVoix"

# Mots anglais que la voix lirait mal : « bow » (l'arc) se dit comme « go »,
# et les verbes « read » et « close » ont une autre prononciation.
$speciaux = @{}
if ($Langue -eq 'anglais') {
  $speciaux = @{
    'bow'   = "<phoneme alphabet='ipa' ph='boʊ'>bow</phoneme>"
    'read'  = "<phoneme alphabet='ipa' ph='ɹiːd'>read</phoneme>"
    'close' = "<phoneme alphabet='ipa' ph='kloʊz'>close</phoneme>"
    'yoyo'  = 'yo-yo'
  }
}

# Coupe le silence au debut et a la fin, en gardant 60 ms de marge.
function Remove-Silence([byte[]]$o) {
  $d = [Text.Encoding]::ASCII.GetString($o, 0, 200).IndexOf('data') + 8
  $i = $d
  while ($i -lt $o.Length - 2 -and [Math]::Abs([int][BitConverter]::ToInt16($o, $i)) -lt 150) { $i += 2 }
  $j = $o.Length - 2 - ($o.Length - $d) % 2
  while ($j -gt $i -and [Math]::Abs([int][BitConverter]::ToInt16($o, $j)) -lt 150) { $j -= 2 }
  $i = [Math]::Max($d, $i - 1920)
  $j = [Math]::Min($o.Length, $j + 1920)
  $n = $j - $i
  $r = New-Object byte[] ($d + $n)
  [Array]::Copy($o, 0, $r, 0, $d)
  [Array]::Copy($o, $i, $r, $d, $n)
  [BitConverter]::GetBytes([int]($d + $n - 8)).CopyTo($r, 4)
  [BitConverter]::GetBytes([int]$n).CopyTo($r, $d - 4)
  , $r
}

$profil = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3('Low')
$profil.Audio = [Windows.Media.MediaProperties.AudioEncodingProperties]::CreateMp3(32000, 1, 64000)
$transcodeur = New-Object Windows.Media.Transcoding.MediaTranscoder

foreach ($ligne in $lignes) {
  $fichier, $texte = $ligne.Split("`t")
  $nom = Split-Path $fichier -Leaf
  # En majuscules, une voix pourrait epeler ; le « s » de « 2 plus 3 » s'entend.
  $dit = if ($speciaux.ContainsKey($texte)) { $speciaux[$texte] } else {
    $texte.ToLower().Replace(' plus ', ' plusse ')
  }
  $vitesse = if ($texte.Contains(' ')) { '-10%' } else { 'slow' }
  $ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='$code'><prosody rate='$vitesse'>$dit</prosody></speak>"
  $memoire = New-Object IO.MemoryStream
  if ($trouvee) {
    $flux = Wait-Operation ($synthese.SynthesizeSsmlToStreamAsync($ssml)) ([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
    [IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($flux).CopyTo($memoire)
    $flux.Dispose()
  } else {
    $wavBrut = Join-Path $travail 'brut.wav'
    $ancienne.SetOutputToWaveFile($wavBrut, $format)
    $ancienne.SpeakSsml($ssml)
    $ancienne.SetOutputToNull()
    $octets = [IO.File]::ReadAllBytes($wavBrut)
    $memoire.Write($octets, 0, $octets.Length)
  }
  $wav = Join-Path $travail ($nom -replace '\.mp3$', '.wav')
  [IO.File]::WriteAllBytes($wav, (Remove-Silence $memoire.ToArray()))
  $mp3 = Join-Path $sortie $nom
  [IO.File]::WriteAllBytes($mp3, (New-Object byte[] 0))
  $source = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($wav)) ([Windows.Storage.StorageFile])
  $cible = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync($mp3)) ([Windows.Storage.StorageFile])
  $pret = Wait-Operation ($transcodeur.PrepareFileTranscodeAsync($source, $cible, $profil)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
  if (-not $pret.CanTranscode) { throw "Conversion impossible : $texte" }
  $asAction.MakeGenericMethod([double]).Invoke($null, @($pret.TranscodeAsync())).Wait()
}
"$($lignes.Count) textes enregistres dans $sortie"
