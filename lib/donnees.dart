/// Un son à apprendre.
class Son {
  const Son(this.lettres, this.famille,
      {this.voyelle = false, this.compose = false});

  /// Lettres affichées sur le bouton.
  final String lettres;

  /// Deux sons de la même famille ne sont jamais proposés ensemble
  /// (ex. « k » et « c » pour carotte).
  final String famille;
  final bool voyelle;

  /// Vrai pour les sons ajoutés en mode moyen (ch, on, ou...).
  final bool compose;

  /// Vrai pour ou, on, an, ai : des sons proches, à travailler ensemble.
  bool get aDistinguer => compose && famillesADistinguer.contains(famille);
}

const famillesADistinguer = {'ou', 'on', 'an', 'ai'};

/// Un mot illustré, écrit avec le son à trouver entre crochets : [b]ateau.
class Mot {
  Mot(String modele, this.image, {String? cle, List<String> autres = const []})
      : avant = modele.substring(0, modele.indexOf('[')),
        lettres =
            modele.substring(modele.indexOf('[') + 1, modele.indexOf(']')),
        apres = modele.substring(modele.indexOf(']') + 1),
        _cle = cle,
        variantes = [for (final a in autres) Mot(a, image)];

  final String avant, lettres, apres, image;

  /// Clé du son quand elle diffère des lettres (ex. le « c » de citron).
  final String? _cle;

  /// Le même mot avec un autre son à trouver, utilisé en mode moyen
  /// (ex. m[ou]ton et mout[on]).
  final List<Mot> variantes;

  String get texte => '$avant$lettres$apres';

  /// Premières lettres dont le son s'entend bien : ni « ch », ni « ph », ni
  /// le « c » de citron ou le « g » de girafe.
  static final _debutFacile = RegExp(
      '^(?:[bdfjklmnqrstvwyz]|p(?!h)|c(?=[aâoœurl])|g(?=[aâorl])|a(?=[bnrv])|o(?=[lrs])|us)');

  /// Le même mot avec sa première lettre à trouver, ou null si elle est
  /// difficile à entendre.
  Mot? get debut => _debutFacile.hasMatch(texte)
      ? Mot('[${texte[0]}]${texte.substring(1)}', image)
      : null;

  /// Le même mot avec, chaque fois, une autre lettre à trouver que la
  /// première (niveau 2).
  late final List<Mot> milieux = [
    for (final (i, c) in (_lettresDuMilieu[texte] ?? '').split('').indexed)
      if (c != texte[i])
        Mot('${texte.substring(0, i)}[${texte[i]}]${texte.substring(i + 1)}',
            image)
  ];

  /// Où sont les lettres muettes et les sons composés du mot.
  late final List<Groupe> groupes = [
    for (final (i, m) in RegExp(r'\((\w+)\)|\{([^}]+)\}')
        .allMatches(_decoupage[texte] ?? '')
        .indexed)
      // Avant ce groupe, 2 signes de plus par groupe précédent.
      Groupe(m.start - 2 * i, m.end - 2 * i - 2, muet: m[1] != null)
  ];

  Son get son => sons[_cle ?? lettres]!;
}

/// Des lettres qui se suivent : muettes, ou qui font ensemble un seul son.
class Groupe {
  const Groupe(this.debut, this.fin, {required this.muet});
  final int debut, fin;
  final bool muet;
}

/// Entre parenthèses les lettres muettes, entre accolades les sons composés.
const _motsDecoupes = '''
ananas avoca(t) arc lama banan(e) bus rob(e) biber{on} bébé arbr(e)
carott(e) canar(d) crab(e) crocodil(e) cactus sac escargo(t) cami{on} koala
ski k{an}g{ou}r{ou} coq c{in}q citr{on} cer(f) p{ou}c(e) glac(e)
pr{in}cess(e) dé dinos{au}r(e) drag{on} salad(e) dix renar(d) mel{on}
ceris(e) frit(es) fromag(e) giraf(e) f{ou}rmi fusé(e) gar(e) gor{ill}(e)
tigr(e) piano li(t) biscui(t) s{ou}ri(s) ju(s) judo j{ou}rnal li{on} livr(e)
vélo m{ou}{ch}(e) tomat(e) miel maïs nuag(e) n{eu}f n{in}ja moto robo(t)
oliv(e) os pizza pomm(e) port(e) plum(e) pie(d) ra(t) ri(z) tract{eu}r
ros(e) serp{en}(t) sav{on} sel se(p)t tortu(e) télévisi{on} tr{oi}(s) lun(e)
lug(e) usin(e) lunett(es) avi{on} valis(e) volc{an} viol{on} kiwi wag{on}
s{an}dwi{ch} taxi box(e) saxo{ph}on(e) yoyo yoga zèbr(e) zéro lézar(d)
{ch}a(t) {ch}ocola(t) va{ch}(e) {ch}eval b{ou}{ch}(e) para{ch}ut(e) {ou}rs
l{ou}(p) p{ou}l(e) hib{ou} m{ou}t{on} c{ou}ronn(e) ball{on} co{ch}{on}
cray{on} p{on}(t) b{on}b{on} tr{om}pett(e) p{om}pi{er} p{an}da g{an}(t)
f{an}tôm(e) j{am}b(e) {am}p{ou}l(e) d{en}(t) t{en}t(e) lap{in} sap{in}
p{in}g{ou}{in} p{ain} m{ain} tr{ain} {ch}{ien} magic{ien} p{oi}r(e)
p{oi}ss{on} ét{oi}l(e) v{oi}tur(e) f{ill}(e) {ch}en{ill}(e) pap{ill}{on}
gren{ouill}(e) citr{ouill}(e) sol{eil} rév{eil} ab{eill}(e) or{eill}(e)
méd{aill}(e) écur{euil} f{euill}(e) f{eu} bl{eu} fl{eu}r {œu}f c{œu}r
d{au}{ph}{in} {ch}{au}ssett(e) bat{eau} gât{eau} cad{eau} {ch}ât{eau}
{oi}s{eau} élé{ph}{an}(t) télé{ph}on(e) {ph}o{qu}(e) m{on}ta{gn}(e)
{ch}{am}pi{gn}{on} ar{ai}{gn}é(e) clé écol(e) pani{er} palmi{er} n{ez}
{ch}èvr(e) planèt(e) sirèn(e) pê{ch}(e) fêt(e) fenêtr(e) bal{ai} l{ai}(t)
{ch}{ai}s(e) bal{ei}n(e) p{ou}l{et} re{qu}{in} perro{qu}{et} {qu}atr(e)
{gu}itar(e) ba{gu}(e) ba{gu}ett(e) s{in}g(e) b{ou}gi(e) cr{oi}ss{an}(t)
p{ou}ss{in} garç{on} glaç{on} m{ai}s{on} fr{ai}s(e) cis{eau}(x) r{ai}s{in}
''';

final _decoupage = {
  for (final m in _motsDecoupes.trim().split(RegExp(r'\s+')))
    m.replaceAll(RegExp('[(){}]'), ''): m
};

/// Les lettres à trouver au niveau 2, en majuscules : jamais la première, ni une
/// lettre muette ou double, ni un morceau de son composé (ch, on, ou, ai...).
const _motsDuNiveau2 = '''
aNANAs aVOCAt aRC lAMA bANANe bUS rOBe bIBERon béBé aRBRe cAROtte cANARd
cRABe cROCODILe cACTUS sAC eSCARGOt cAMion koaLA sKI kanGouRou cOQ cinQ
cITRon gLAce pRincesse dINOsauRe dRAGon sALADe dIx rENARd mELon cERIse
fRITes fROMAge gIRAFe fouRMI fUsée gARe gORille tIGRe piaNO lIt bISCuit
souRIs jUs jUDO jouRNAL lIVRe véLO tOMATe mieL maïS neuF ninJA mOTO rOBOt
oLIVe oS pIzzA pORTe pLUMe rAt rIz tRACTeur rOse serPent sAVon seL tORTue
téLéVIsion tRois lUNe lUge usINe lUNettes aVion vALIse vOLCan vioLon kIWI
wAGon sandWIch tAXI bOXe sAXOphONe yoYo yoGA zèBRe zéRO léZARd chAt
chOCOLAt vAche chEVAL pARAchUTe ourS pouLe hIBou mouTon couRonne bAllon
cOchon cRaYon bonBon tRomPette pomPier panDA fanTôMe jamBe amPouLe tenTe
lAPin sAPin pinGouin tRain mAgIcien poiRe éToiLe voiTURe chENille pAPillon
gRENouille cITRouille sOLeil réVeil aBeille oReille méDaille éCUReuil bLeu
fLeuR œuF cœuR bATeau gâTeau cADeau châTeau éLéphant téLéphONe phOQue
monTAgne chamPIgnon aRaignée cLé éCOLe pANier pALMier chèVRe pLANèTe
sIRèNe fêTe fENêTRe bALai bALeiNe pouLet reQuin perrOQuet quaTRe guiTARe
bAgue bAguette cRoissant gArçon gLAçon fRaise cIseaux
''';

final _lettresDuMilieu = {
  for (final m in _motsDuNiveau2.trim().split(RegExp(r'\s+')))
    m.toLowerCase(): m
};

const sons = <String, Son>{
  'a': Son('a', 'a', voyelle: true),
  'b': Son('b', 'b'),
  'c': Son('c', 'k'),
  'c_s': Son('c', 's'),
  'd': Son('d', 'd'),
  'e': Son('e', 'eu', voyelle: true),
  'f': Son('f', 'f'),
  'g': Son('g', 'g'),
  'i': Son('i', 'i', voyelle: true),
  'j': Son('j', 'j'),
  'k': Son('k', 'k'),
  'l': Son('l', 'l'),
  'm': Son('m', 'm'),
  'n': Son('n', 'n'),
  'o': Son('o', 'o', voyelle: true),
  'p': Son('p', 'p'),
  'q': Son('q', 'k'),
  'r': Son('r', 'r'),
  's': Son('s', 's'),
  't': Son('t', 't'),
  'u': Son('u', 'u', voyelle: true),
  'v': Son('v', 'v'),
  'w': Son('w', 'v'),
  'x': Son('x', 'ks'),
  'y': Son('y', 'i'),
  'z': Son('z', 'z'),
  'ch': Son('ch', 'ch', compose: true),
  'ou': Son('ou', 'ou', voyelle: true, compose: true),
  'on': Son('on', 'on', voyelle: true, compose: true),
  'om': Son('om', 'on', voyelle: true, compose: true),
  'an': Son('an', 'an', voyelle: true, compose: true),
  'am': Son('am', 'an', voyelle: true, compose: true),
  'en': Son('en', 'an', voyelle: true, compose: true),
  'in': Son('in', 'in', voyelle: true, compose: true),
  'ain': Son('ain', 'in', voyelle: true, compose: true),
  'ien': Son('ien', 'in', voyelle: true, compose: true),
  'oi': Son('oi', 'oi', voyelle: true, compose: true),
  'ill': Son('ill', 'i', compose: true),
  'ouill': Son('ouill', 'ouill', compose: true),
  'eil': Son('eil', 'eil', compose: true),
  'eill': Son('eill', 'eil', compose: true),
  'aill': Son('aill', 'ail', compose: true),
  'euil': Son('euil', 'euil', compose: true),
  'euill': Son('euill', 'euil', compose: true),
  'eu': Son('eu', 'eu', voyelle: true, compose: true),
  'oeu': Son('œu', 'eu', voyelle: true, compose: true),
  'au': Son('au', 'o', voyelle: true, compose: true),
  'eau': Son('eau', 'o', voyelle: true, compose: true),
  'ph': Son('ph', 'f', compose: true),
  'gn': Son('gn', 'gn', compose: true),
  'é': Son('é', 'é', voyelle: true, compose: true),
  'er': Son('er', 'é', voyelle: true, compose: true),
  'ez': Son('ez', 'é', voyelle: true, compose: true),
  'è': Son('è', 'é', voyelle: true, compose: true),
  'ê': Son('ê', 'é', voyelle: true, compose: true),
  'ai': Son('ai', 'ai', voyelle: true, compose: true),
  'ei': Son('ei', 'é', voyelle: true, compose: true),
  'et': Son('et', 'é', voyelle: true, compose: true),
  'qu': Son('qu', 'k', compose: true),
  'gu': Son('gu', 'g', compose: true),
  'g_j': Son('g', 'j', compose: true),
  'ss': Son('ss', 's', compose: true),
  'ç': Son('ç', 's', compose: true),
  's_z': Son('s', 'z', compose: true),
};

final mots = <Mot>[
  // Sons simples
  Mot('[a]nanas', '🍍'),
  Mot('[a]vocat', '🥑'),
  Mot('[a]rc', '🏹'),
  Mot('l[a]ma', '🦙'),
  Mot('[b]anane', '🍌'),
  Mot('[b]us', '🚌'),
  Mot('ro[b]e', '👗'),
  Mot('[b]iberon', '🍼'),
  Mot('[b]ébé', '👶'),
  Mot('ar[b]re', '🌳'),
  Mot('[c]arotte', '🥕'),
  Mot('[c]anard', '🦆'),
  Mot('[c]rabe', '🦀'),
  Mot('[c]rocodile', '🐊'),
  Mot('[c]actus', '🌵'),
  Mot('sa[c]', '🎒'),
  Mot('es[c]argot', '🐌'),
  Mot('[c]amion', '🚚', autres: ['cami[on]']),
  Mot('[k]oala', '🐨'),
  Mot('s[k]i', '🎿'),
  Mot('[k]angourou', '🦘', autres: ['kangour[ou]', 'k[an]gourou']),
  Mot('co[q]', '🐓'),
  Mot('cin[q]', '5️⃣'),
  Mot('[c]itron', '🍋', cle: 'c_s', autres: ['citr[on]']),
  Mot('[c]erf', '🦌', cle: 'c_s'),
  Mot('pou[c]e', '👍', cle: 'c_s', autres: ['p[ou]ce']),
  Mot('gla[c]e', '🍦', cle: 'c_s'),
  Mot('prin[c]esse', '👸', cle: 'c_s'),
  Mot('[d]é', '🎲'),
  Mot('[d]inosaure', '🦕'),
  Mot('[d]ragon', '🐉', autres: ['drag[on]']),
  Mot('sala[d]e', '🥗'),
  Mot('[d]ix', '🔟'),
  Mot('r[e]nard', '🦊'),
  Mot('m[e]lon', '🍈', autres: ['mel[on]']),
  Mot('c[e]rise', '🍒'),
  Mot('[f]rites', '🍟'),
  Mot('[f]romage', '🧀'),
  Mot('gira[f]e', '🦒'),
  Mot('[f]ourmi', '🐜', autres: ['f[ou]rmi']),
  Mot('[f]usée', '🚀'),
  Mot('[g]are', '🚉'),
  Mot('[g]orille', '🦍'),
  Mot('ti[g]re', '🐯'),
  Mot('p[i]ano', '🎹'),
  Mot('l[i]t', '🛏️'),
  Mot('b[i]scuit', '🍪'),
  Mot('sour[i]s', '🐭', autres: ['s[ou]ris']),
  Mot('[j]us', '🧃'),
  Mot('[j]udo', '🥋'),
  Mot('[j]ournal', '📰', autres: ['j[ou]rnal']),
  Mot('[l]ion', '🦁', autres: ['li[on]']),
  Mot('[l]ivre', '📖'),
  Mot('vé[l]o', '🚲'),
  Mot('[m]ouche', '🪰', autres: ['m[ou]che']),
  Mot('to[m]ate', '🍅'),
  Mot('[m]iel', '🍯'),
  Mot('[m]aïs', '🌽'),
  Mot('[n]uage', '☁️'),
  Mot('[n]euf', '9️⃣'),
  Mot('[n]inja', '🥷'),
  Mot('m[o]to', '🏍️'),
  Mot('r[o]bot', '🤖'),
  Mot('[o]live', '🫒'),
  Mot('[o]s', '🦴'),
  Mot('[p]izza', '🍕'),
  Mot('[p]omme', '🍎'),
  Mot('[p]orte', '🚪'),
  Mot('[p]lume', '🪶'),
  Mot('[p]ied', '🦶'),
  Mot('[r]at', '🐀'),
  Mot('[r]iz', '🍚'),
  Mot('t[r]acteur', '🚜'),
  Mot('[r]ose', '🌹'),
  Mot('[s]erpent', '🐍', autres: ['serp[en]t']),
  Mot('[s]avon', '🧼', autres: ['sav[on]']),
  Mot('[s]el', '🧂'),
  Mot('[s]ept', '7️⃣'),
  Mot('tor[t]ue', '🐢'),
  Mot('[t]élévision', '📺'),
  Mot('[t]rois', '3️⃣'),
  Mot('l[u]ne', '🌙'),
  Mot('l[u]ge', '🛷'),
  Mot('[u]sine', '🏭'),
  Mot('l[u]nettes', '👓'),
  Mot('a[v]ion', '✈️', autres: ['avi[on]']),
  Mot('[v]alise', '🧳'),
  Mot('[v]olcan', '🌋', autres: ['volc[an]']),
  Mot('[v]iolon', '🎻', autres: ['viol[on]']),
  Mot('ki[w]i', '🥝'),
  Mot('[w]agon', '🚃', autres: ['wag[on]']),
  Mot('sand[w]ich', '🥪', autres: ['s[an]dwich']),
  Mot('ta[x]i', '🚕'),
  Mot('bo[x]e', '🥊'),
  Mot('sa[x]ophone', '🎷'),
  Mot('[y]oyo', '🪀'),
  Mot('[y]oga', '🧘'),
  Mot('[z]èbre', '🦓'),
  Mot('[z]éro', '0️⃣'),
  Mot('lé[z]ard', '🦎'),

  // Sons composés
  Mot('[ch]at', '🐱'),
  Mot('[ch]ocolat', '🍫'),
  Mot('va[ch]e', '🐮'),
  Mot('[ch]eval', '🐴'),
  Mot('bou[ch]e', '👄', autres: ['b[ou]che']),
  Mot('para[ch]ute', '🪂'),
  Mot('[ou]rs', '🐻'),
  Mot('l[ou]p', '🐺'),
  Mot('p[ou]le', '🐔'),
  Mot('hib[ou]', '🦉'),
  Mot('m[ou]ton', '🐑', autres: ['mout[on]']),
  Mot('c[ou]ronne', '👑'),
  Mot('ball[on]', '🎈'),
  Mot('coch[on]', '🐷'),
  Mot('cray[on]', '✏️'),
  Mot('p[on]t', '🌉'),
  Mot('bonb[on]', '🍬'),
  Mot('tr[om]pette', '🎺'),
  Mot('p[om]pier', '🧑‍🚒'),
  Mot('p[an]da', '🐼'),
  Mot('g[an]t', '🧤'),
  Mot('f[an]tôme', '👻'),
  Mot('j[am]be', '🦵'),
  Mot('[am]poule', '💡', autres: ['amp[ou]le']),
  Mot('d[en]t', '🦷'),
  Mot('t[en]te', '⛺'),
  Mot('lap[in]', '🐰'),
  Mot('sap[in]', '🎄'),
  Mot('p[in]gouin', '🐧'),
  Mot('p[ain]', '🍞'),
  Mot('m[ain]', '✋'),
  Mot('tr[ain]', '🚆'),
  Mot('ch[ien]', '🐶'),
  Mot('magic[ien]', '🧙'),
  Mot('p[oi]re', '🍐'),
  Mot('p[oi]sson', '🐟', autres: ['poiss[on]']),
  Mot('ét[oi]le', '⭐'),
  Mot('v[oi]ture', '🚗'),
  Mot('f[ill]e', '👧'),
  Mot('chen[ill]e', '🐛'),
  Mot('pap[ill]on', '🦋', autres: ['papill[on]']),
  Mot('gren[ouill]e', '🐸'),
  Mot('citr[ouill]e', '🎃'),
  Mot('sol[eil]', '☀️'),
  Mot('rév[eil]', '⏰'),
  Mot('ab[eill]e', '🐝'),
  Mot('or[eill]e', '👂'),
  Mot('méd[aill]e', '🏅'),
  Mot('écur[euil]', '🐿️'),
  Mot('f[euill]e', '🍃'),
  Mot('f[eu]', '🔥'),
  Mot('bl[eu]', '🔵'),
  Mot('fl[eu]r', '🌸'),
  Mot('[œu]f', '🥚', cle: 'oeu'),
  Mot('c[œu]r', '❤️', cle: 'oeu'),
  Mot('d[au]phin', '🐬'),
  Mot('ch[au]ssette', '🧦'),
  Mot('bat[eau]', '⛵'),
  Mot('gât[eau]', '🎂'),
  Mot('cad[eau]', '🎁'),
  Mot('chât[eau]', '🏰'),
  Mot('ois[eau]', '🐦'),
  Mot('élé[ph]ant', '🐘', autres: ['éléph[an]t']),
  Mot('télé[ph]one', '📱'),
  Mot('[ph]oque', '🦭'),
  Mot('monta[gn]e', '⛰️', autres: ['m[on]tagne']),
  Mot('champi[gn]on', '🍄', autres: ['champign[on]', 'ch[am]pignon']),
  Mot('arai[gn]ée', '🕷️', autres: ['ar[ai]gnée']),
  Mot('cl[é]', '🔑'),
  Mot('[é]cole', '🏫'),
  Mot('pani[er]', '🧺'),
  Mot('palmi[er]', '🌴'),
  Mot('n[ez]', '👃'),
  Mot('ch[è]vre', '🐐'),
  Mot('plan[è]te', '🪐'),
  Mot('sir[è]ne', '🧜‍♀️'),
  Mot('p[ê]che', '🍑'),
  Mot('f[ê]te', '🎉'),
  Mot('fen[ê]tre', '🪟'),
  Mot('bal[ai]', '🧹'),
  Mot('l[ai]t', '🥛'),
  Mot('ch[ai]se', '🪑'),
  Mot('bal[ei]ne', '🐳'),
  Mot('poul[et]', '🍗', autres: ['p[ou]let']),
  Mot('re[qu]in', '🦈'),
  Mot('perro[qu]et', '🦜'),
  Mot('[qu]atre', '4️⃣'),
  Mot('[gu]itare', '🎸'),
  Mot('ba[gu]e', '💍'),
  Mot('ba[gu]ette', '🥖'),
  Mot('sin[g]e', '🐒', cle: 'g_j'),
  Mot('bou[g]ie', '🕯️', cle: 'g_j', autres: ['b[ou]gie']),
  Mot('croi[ss]ant', '🥐', autres: ['croiss[an]t']),
  Mot('pou[ss]in', '🐥', autres: ['p[ou]ssin']),
  Mot('gar[ç]on', '👦', autres: ['garç[on]']),
  Mot('gla[ç]on', '🧊', autres: ['glaç[on]']),
  Mot('mai[s]on', '🏠', cle: 's_z', autres: ['mais[on]', 'm[ai]son']),
  Mot('frai[s]e', '🍓', cle: 's_z', autres: ['fr[ai]se']),
  Mot('ci[s]eaux', '✂️', cle: 's_z'),
  Mot('rai[s]in', '🍇', cle: 's_z', autres: ['r[ai]sin']),
];
