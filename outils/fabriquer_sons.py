"""Fabrique assets/sons/*.wav avec la voix française de Windows.

Usage : python outils/fabriquer_sons.py   (Windows)
Chaque son vient de sons.txt : nom=phonétique. Les consonnes sont suivies d'un
petit « e » (je, se, le, gue...). Pour utiliser sa propre voix,
il suffit de remplacer un fichier .wav de assets/sons par un enregistrement.
"""
import array, pathlib, subprocess, tempfile, wave

ICI = pathlib.Path(__file__).resolve().parent
SORTIE = ICI.parent / "assets" / "sons"
SOUFFLES = {"s", "ks", "f", "ch"}


def renforcer(a, n):
    """Monte le souffle du début à un tiers environ du volume de la voyelle."""
    e = [(sum(x * x for x in a[i:i + n]) / n) ** .5 for i in range(0, len(a) - n, n)]
    voyelle = next(i for i, v in enumerate(e) if v > max(e) * .4)
    souffle = sorted(e[:voyelle])[voyelle // 2]
    plus = max(1, min(6, max(e) / 3 / souffle))
    fin, pente = (voyelle - 1) * n, 3 * n  # retour progressif au volume normal
    return array.array("h", (int(max(-32000, min(32000, x * (
        1 + (plus - 1) * max(0, min(1, (fin - i) / pente)))))) for i, x in enumerate(a)))


PS = r"""param($Liste,$Sortie)
Add-Type -AssemblyName System.Speech
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$s.SelectVoiceByHints('NotSet','NotSet',0,[Globalization.CultureInfo]'fr-FR')
foreach ($l in [IO.File]::ReadAllLines($Liste,[Text.Encoding]::UTF8)) {
  $k,$ipa = $l.Split('=')
  $s.SetOutputToWaveFile("$Sortie\$k.wav")
  $s.SpeakSsml("<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='fr-FR'><prosody rate='slow'><phoneme alphabet='ipa' ph='$ipa'>x</phoneme></prosody></speak>")
  $s.SetOutputToNull()
}
$s.Dispose()
"""
with tempfile.TemporaryDirectory() as tmp:
    tmp = pathlib.Path(tmp)
    (tmp / "gen.ps1").write_text(PS, encoding="utf-8-sig")
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
                    str(tmp / "gen.ps1"), str(ICI / "sons.txt"), str(tmp)], check=True)
    SORTIE.mkdir(parents=True, exist_ok=True)
    for brut in sorted(tmp.glob("*.wav")):
        nom = brut.stem
        with wave.open(str(brut)) as w:
            taux, a = w.getframerate(), array.array("h", w.readframes(w.getnframes()))
        n = taux // 100
        e = [(sum(x * x for x in a[i:i + n]) / n) ** .5 for i in range(0, len(a) - n, n)]
        fort = [i for i, v in enumerate(e) if v > max(e) * .04]
        a = a[max(0, fort[0] - 1) * n:(fort[-1] + 2) * n]
        if nom in SOUFFLES:  # sans cela, on n'entend presque que le « e »
            a = renforcer(a, n)
        # Même volume pour tous, sans saturer.
        moyen = (sum(sorted((v * v for v in e), reverse=True)[:8]) / 8) ** .5
        gain = min(5000 / moyen, 30000 / max(map(abs, a)))
        a = array.array("h", (int(x * gain) for x in a))
        fondu = min(len(a) // 4, taux // 50)
        for i in range(fondu):
            a[-1 - i] = a[-1 - i] * i // fondu
        vide = array.array("h", [0]) * (taux // 10)
        with wave.open(str(SORTIE / f"{nom}.wav"), "wb") as w:
            w.setparams((1, 2, taux, 0, "NONE", ""))
            w.writeframes((vide + a + vide).tobytes())
        print(f"{nom:8} {len(a) * 1000 // taux} ms, gain {gain:.1f}")
