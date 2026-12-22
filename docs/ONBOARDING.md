# Worktide — onboarding

> Trenutna resnica o projektu. Preberi celoto pred delom. Zgodovina sej je v `SESSIONS.md`.
> Ko se odločitev spremeni, popravi ta dokument v isti seji.

## 1. Kaj je aplikacija

Planer delovnega dneva za Naceta: naloge po projektih in razpored dneva. **Glavni namen (2026-11-09): telefon na mizi kot stalen opomnik prioritet.** Ločena načina »navaden« in »fokus« (predlogi z 2026-11-09) sta umaknjena (Nace, 2026-11-10); glej §5. Brez dnevnih ciljev (odstranjeno 2026-11-09, da app ostane preprost). Dan ureja na **Macu**,
**telefon** je ves čas odklenjen ob njem in kaže razpored. Ima tudi zaklepanje
aplikacij kot Still Focused in animiran **orb** iz Still Focused, ki kaže napredek dneva.

Del družine Berna aplikacij; design system `BernaDesignSystem` (`../Berna-Design_System`).

## 2. Odločitve

Odločeno z Nacetom 2026-11-02. Ne spreminjaj brez njegovega soglasja.

| Področje | Odločitev |
|---|---|
| Ime | **Worktide.** App Store (ZDA): prosto. worktide.com in worktide.app zasedeni; .io in .co sta bili videti prosti. Blagovna znamka ni uradno preverjena (TMview). |
| Odnos do Still Focused | **Dve ločeni aplikaciji.** Worktide prevzame kodo, ki jo potrebuje (orb, Screen Time, Live Activity), Still Focused ostane samostojna. |
| Platforme | **iPhone + Mac** (SwiftUI, sinhronizacija prek iCloud). Windows/splet ne zdaj, razširiva po potrebi. |
| Prikaz dneva | Na telefonu velik orb in pod njim **seznam nalog dneva po projektih** (kljukica, ime, ura pri razporejenih) ter gumb »Start focus«. Postavitev (c) s cilji in cilji v celoti so odstranjeni (Nace, 2026-11-09): app naj ostane preprost. Na Macu ni navigacije; dneve menjajo puščice v glavi. |
| Orb | Brez obročev in števcev. **Vsaka obkljukana naloga premakne orb za eno fazo** (6 faz, nato znova od 1); odkljukanje ga vrne. Orb je vedno poln in svetel (brez zatemnjenega stanja mirovanja). Pas z orbom je bil v obeh temah črn (Nace, 2026-11-11); **od 2026-12-11 je na Macu v svetlem videzu svetel**; ob gumbu »End focus« v fokusu tiha oznaka »iPhone apps locked« (Nace, 2026-12-11), z vidnim robom, orb pa je tam narisan temno (»črnilo«); v poskusnih videzih Aurora je pas stekleni kot kartice (Nace, 2026-11-15: »banner visually same as cards«). Različica »po času, samo v fokusu« z 2026-11-09 je umaknjena (Nace, 2026-11-10). |
| Projekti in naloge | **Projekti so neobvezni (Nace, 2026-11-11):** naloga je lahko samostojna (`projectID == nil`). Samostojne naloge so pod tihim naslovom **»Others«** (`iconSubtle`, kot v Reminders) med projekti, na obeh napravah; njegovo mesto (`othersPlace`) se sinhronizira prek iCloud (zapis `State`), premika se z Move Up/Down, na Macu tudi z vlečenjem naslova (Nace, 2026-12-11). »Others« se pokaže, ko ima odprte naloge ali odprto polje. **Dodajanje (Nace, 2026-11-11, izbrana prva različica):** »Add task« je zadnja vrstica vsake kartice in se ob kliku spremeni v polje (Enter doda in ostane za naslednjo, »x« ali Esc zapre); gumb »New project« ob naslovu Tasks odpre okence za ime projekta. Vlečenje premakne nalogo v projekt ali iz njega. **Projekt = skupina nalog** (npr. Gemini Bilje, Vilintra, Novacore Group; navadno ~3 naloge). **Naloga je najmanjša enota:** ima svoj gumb »narejeno« in v urniku svoj okvir. V urnik se prenese naloga, projekt ne. Na Macu je seznam vseh nalog po projektih, vse vrstice so enake; razporejena naloga ima desno začetek (»Start 9:00«), nerazporejena nima ničesar (Nace, 2026-11-11: okvir »No time« odstranjen; v urnik gre z vlečenjem, desnim klikom »Add to Schedule« ali ⌘E). Siva je samo opravljena naloga (Nace, 2026-11-09). **Obkljukane naloge gredo na dno seznama** (Nace, 2026-11-10). Vrstni red odprtih nalog je od 2026-11-11 ročen (glej §3). |
| Profili | **Ni profilov (Nace, 2026-12-01).** Worktide je samo za delovni dan; Work/Personal (2026-11-18) odstranjen, ker je razvodenil namen. Osebna opravila gredo po potrebi v navaden projekt. Stari podatki s `profileID` se naložijo na skupni seznam. |
| Prostor | Orb mora deliti zaslon s planom; postavitev premisliti, da plan ostane berljiv. |
| Zaklepanje aplikacij | Screen Time kot v Still Focused, **ročno z gumbom Start**. **v2 (2026-12-09, `docs/v2-design.md`):** zaklepanje je vklopljeno (zastavice `SCREEN_TIME` ni več); zaklep sledi sinhroniziranemu fokusu, zato zaklene tudi, ko fokus začne Mac. Aplikacije se izbirajo samo z **gumbom z zobnikom spodaj levo** (nastavitev na telefonu ni). Prvi »Start focus« enkrat vpraša za dostop in aplikacije (`hasAskedForApps`). **Konec fokusa na obeh napravah gre skozi izziv** »Connect 1 to 6« (iz Still Focused, `Sources/Shared/Challenge/`). |
| Mac | **Oboje:** navadno okno za načrtovanje in ikona v menijski vrstici za hiter vnos. Okno: brez navigacije, **pas z orbom na vrhu** (postavitev 3, Nace 2026-11-09): orb 134 px (20 % večji, Nace 2026-11-11), »X of Y tasks done«, gumb »Start focus«; pod njim naloge in urnik. Naslova »Tasks« in »Schedule« sta nad karticama, ne v njih (Nace, 2026-11-10). |
| Design | Zasloni se oblikujejo v **Claude aplikaciji (Claude Design)**, ne v Figmi. Berna Design System od 2026-11-10 podpira tudi **macOS 15+** (dodano: `BernaFont.footnoteStrong` 13 semibold, `BernaSize.controlCompact` 28, velikost gumba `.compact`, hover na gumbih, Mac velikosti za `BernaSection`/`BernaRow`). V kodi vedno Berna komponente in **Berna pisava (Open Sans)** tudi na Macu (Nace, 2026-11-10); accent je moder (#2756D9 / #5B8CFF, `BernaTheme.worktide`). **Videz »Mist« (Nace, 2026-11-15):** steklene kartice in pas z orbom na rahlem sivo-modrem oblaku, na Macu in telefonu (Berna `BernaBackdrop` + `BernaGlassSurface`). Na telefonu orb nima kartice, lebdi na ozadju. Berna pravilo 4 je zato spremenjeno za vse Berna aplikacije (Nace, 2026-11-15): steklene kartice in ozadje vedno skupaj. |

## 3. Koda

Opis sedanjega stanja kode. Kako je do njega prišlo, je v `SESSIONS.md`.

### Projekt in tarče

- `project.yml` (XcodeGen) → `xcodegen generate` → `Worktide.xcodeproj`. Različica 1.1, build 9 (Mac; iPhone 7); macOS 15 in iOS 18.
- `WorktideMac` (`Sources/Mac` in `Sources/Shared`) in `WorktidePhone` (`Sources/iPhone` in `Sources/Shared`; samo iPhone, pokončno) imata isti bundle id `com.nacebertoncelj.worktide`: en zapis v App Store za oba.
- `WorktideShield` in `WorktideShieldAction` sta razširitvi telefona za zaklenjene aplikacije. Testni tarči sta `WorktideTests` in `WorktidePhoneUITests`.
- Mac teče v peskovniku; `Resources/container-migration.plist` ob prvem zagonu preseli podatke izpred peskovnika.
- Ikona za Mac je v formatu Icon Composer (`Resources/WorktideMac.icon`), ker macOS 26 starejše ikone postavi v sivo ploščico. Preverjaj jo z izrisom `NSWorkspace.icon(forFile:)`, ne z ogledom PNG.
- Namestitev na telefon: `xcodebuild -scheme WorktidePhone -destination 'id=<telefon>' -allowProvisioningUpdates build`, nato `xcrun devicectl device install app`.

### Shared (`Sources/Shared`)

- **Model (`DayPlan.swift`):** `Project` (ime) in `PlanTask` (ime, opravljeno, dan, neobvezen `projectID`, neobvezen začetek `start`, trajanje `duration`). `DayPlan` so pravila dneva kot čiste funkcije: korak pol ure, prosti termin, prekrivanje v urniku (`columns`), faza orba.
- **`DayStore`:** hrani `content` (projekti, naloge vseh dni, `hasExamples`), dan na zaslonu, `focusStart` in `othersPlace`. Vsaka uporabnikova sprememba gre skozi `DayStore.change`: shrani, sporoči v iCloud in je korak razveljavitve. `focusStart` in `othersPlace` nista del `content`, zato ju razveljavitev ne spremeni.
- **Vrstni red nalog je ročen.** Opravljena naloga ostane približno 1,6 s prečrtana, nato zapusti seznam na obeh napravah; orb jo še šteje.
- **Projekti so neobvezni.** Naloge brez projekta so pod naslovom »Others«, ki stoji med projekti; njegovo mesto je `othersPlace` in se premika z `moveGroup`. »Others« se pokaže, ko ima odprte naloge ali odprto polje za novo nalogo; lahko se samo premika.
- **Vidnost projektov (`isShown`):** projekt z vsemi današnjimi nalogami opravljenimi se skrije; projekt brez današnjih nalog ostane viden. Nov projekt gre na vrh (Nace, 2026-12-08). Brisanje projekta izbriše njegove naloge na vseh dnevih; če ima naloge, prej vpraša. Katere skupine so na zaslonu in v kakšnem vrstnem redu, odloča eno pravilo za obe napravi: `DayStore.shownGroups` (`DayStoreGroups.swift`).
- **Dnevi:** naloga pripada dnevu. Nedokončane naloge prejšnjih dni se premaknejo na danes brez ure (nastavitev, privzeto vključena): ob zagonu, ko aplikacija pride v ospredje, in ob polnoči. Tudi ročni premik na drug dan nalogi odvzame uro.
- **Primeri:** prvi zagon pokaže razlagalne primere. Prva lastna naloga ali projekt jih počisti (Nace, 2026-12-08), da jih prvi odgovor iCloud ne more pobrisati skupaj z uporabnikovimi podatki.
- **Orb (`Orb/`):** `OrbView` je isti za obe platformi. Vsaka opravljena naloga ga premakne za eno fazo (6 faz, nato znova); korake vodi `OrbStepper`. Zunaj fokusa je miren, v fokusu 15 % večji in živ (`isActive`, `focusGrowth`) in iz svojih delcev izriše čas fokusa (`digits`).
- **Izziv (`Challenge/`):** »End focus?« – poveži kroge 1 do 6 v eni potezi; isti `ChallengeView` za obe platformi.
- **Ostalo:** `WorktideColors` (tema `BernaTheme.worktide`), `WorktideBackdrop` (ozadje za steklenimi karticami), `WorktideLaunch` (zagonska animacija Ripple, na obeh napravah), `FocusSequence` (prehod v fokus kot zaporedje), `WorktideMenu` (lasten meni na desni klik, samo Mac).

### iPhone (`Sources/iPhone`)

- En zaslon `TodayView`, vedno v temni temi (Nace, 2026-11-15). Zaslon ostane prižgan, dokler je aplikacija v ospredju. Nastavitev na telefonu ni.
- **Postavitev:** zgoraj orb brez kartice, števca in datuma. Pod njim odprte naloge dneva po skupinah: vsaka skupina (projekt ali »Others«) ima naslov in pod njim svojo stekleno kartico. Spodaj na sredini »Start focus«, levo gumb z zobnikom (»Locked apps«), desno »+«.
- **Vrstica naloge:** kljukica, ime in pri razporejenih ura. Ob uri je modra oznaka »Now« (naloga je v teku) ali »Next« (prva naslednja, če nič ni v teku); ura zamujene naloge je v opozorilni barvi.
- **Ura in aktivna naloga (Nace, 2026-12-22):** razporejena naloga kaže začetek in konec (»10:00–10:45«, `DayPlan.timeRange`) v svoji vrstici pod imenom, manjše (`footnote`); v teku z »Now« spredaj. V fokusu je aktivna naloga (v urniku zdaj) poudarjena na svojem mestu v kartici projekta s slogom »Soft tint«: samo rahla modra podlaga (`WorktideColor.accentTintFaint`, za `BernaSpacing.sm` znotraj vrstice, brez roba), »Now« modro, ime svetlo (ostale sive), ista velikost. Njen projekt gre na vrh seznama, ostali ohranijo vrstni red (`DayStore.activeTask`, `shownGroups(active:)`). Drugih slogov in izbir v Tweaks ni več; Tweaks je samo v Debug buildu (»Load test day«).
- **Kretnje:** dotik kljukice nalogo opravi, dotik imena ga ureja. Poteg levo pokaže »Delete«, poteg desno »Tomorrow«; dolg poteg izvede takoj. Dolg pritisk nalogo dvigne za vlečenje, tudi v drugo skupino. Naloga nima menija.
- **Razveljavitev:** telefon nima `UndoManager`. Po kljukici, brisanju ali premiku na jutri se namesto gumba fokusa za 4 s pokaže sporočilo z gumbom »Undo« (`UndoOffer`, ki razveljavi točno to spremembo).
- **Dodajanje:** vsak projekt se konča s tiho vrstico »Add task«; »Others« jo ima, ko ima naloge. Enter doda nalogo in ostane za naslednjo, kljukica zgoraj desno zapre tipkovnico, »x« prekliče. »+« ponudi »New Task« (polje v »Others«) in »New Project«.
- **Naslov projekta:** dolg pritisk odpre meni Rename, Move Up, Move Down, Delete Project; »Others« ima samo premikanje. Vsi meniji na telefonu so sistemski (Nace, 2026-12-08).
- Ko je vse opravljeno, se pokaže »All done for today«. Dokler so v seznamu primeri, je nad njim vrstica »These are examples · Clear«.

### Mac (`Sources/Mac`)

- **Okno `PlanningView`:** brez navigacije. Na vrhu `FocusBand`, pod njim `TasksColumn` in `ScheduleColumn`. Dan je v naslovni vrstici, ob njem puščici za dan, gumb »Today« in zobnik za nastavitve.
- **`FocusBand`:** stekleni pas z orbom, »X of Y tasks done« (samo na Macu) in gumbom »Start focus« / »End focus«. V svetlem videzu je orb narisan temno.
- **Naloge:** vsaka skupina ima svojo kartico z imenom in menijem. Razporejena naloga ima desno začetek in konec kot telefon (»10:00–10:45«, v teku »Now 10:00–10:45«; Nace, 2026-12-22). »Add task« je zadnja vrstica kartice in se ob kliku spremeni v polje: Enter doda in ostane, »x« ali Esc zapre. »New project« odpre okence za ime, nato polje za prvo nalogo.
- **Urejanje:** ime se ureja na mestu z dvojnim klikom ali »Rename«. Desni klik na nalogo odpre lasten meni (opravljeno, urnik, preimenuj, naslednji dan, izbriši). Naloga se vleče po seznamu, v drugo skupino ali na urnik; skupina se premika z Move Up / Move Down ali z vlečenjem naslova.
- **Urnik:** vsaka razporejena naloga ima svoj okvir. Vlečenje kaže predogled in se ujame na pol ure. Ročaja na zgornjem in spodnjem robu okvirja spremenita začetek in konec, najmanj pol ure. Naloge ob istem času stojijo ena ob drugi; črta kaže trenutni čas.
- **Stolpca:** privzeto enako široka. Ročaj med njima je viden pod kazalcem; blizu sredine se prime nanjo, dvojni klik vrne na sredino, širina se shrani. V ozkem oknu gre urnik pod naloge.
- **Razveljavi:** ⌘Z / ⇧⌘Z; korak je cel posnetek `content`. Koraki se zavržejo ob začetku fokusa, ob spremembi z druge naprave in ob samodejnem premiku nalog na danes.
- **Videz:** temni je privzet, svetlega uporabnik izbere v nastavitvah; sistemu ne sledi (Nace, 2026-12-11).
- **Gibanje:** samo `BernaMotion`; Reduce Motion izklopi gibanje v `PlanningView`.
- **Ni narejeno:** ikona v menijski vrstici za hiter vnos.

### Fokus in zaklepanje aplikacij

- **Eno stanje:** `DayStore.focusStart`, sinhronizirano; gumb je na obeh napravah.
- **V fokusu se seznam samo kljuka (Nace, 2026-12-07):** ni dodajanja, preimenovanja, premikanja, brisanja ne menijev. Kartice ostanejo kot obrobe, vidne so samo skupine z odprtimi nalogami, barve so sive. Na Macu urnik ostane, a se ne ureja.
- **Konec fokusa gre na obeh napravah skozi izziv:** na telefonu čez cel zaslon, na Macu kot okence. Če fokus konča druga naprava, se izziv zapre sam.
- **Zaklepanje (`FocusShield`, Screen Time):** zaklep sledi `focusStart`, zato telefon zaklene tudi fokus, ki ga začne Mac. Izbor aplikacij ostane na telefonu. Aplikacije se izbirajo samo z gumbom z zobnikom; v fokusu gumba ni.
- **Prvo vprašanje:** prvi »Start focus« na telefonu pokaže pojasnilo, nato enkrat vpraša za Screen Time in aplikacije (`hasAskedForApps`); fokus se začne ne glede na odgovor. Če fokus pride z Maca, preden je telefon vprašal, vpraša ob odprtju aplikacije (Nace, 2026-12-11).
- **Sporočila:** ko se ob začetku fokusa kaj zaklene, telefon pokaže pasico »Other apps stay locked while you’re in focus.« Mac ima v fokusu ob gumbu oznako »iPhone apps locked«.
- **Zaklenjena aplikacija:** `WorktideShield` čez njo nariše »You’re in focus«; gumb »Back to work« (`WorktideShieldAction`) jo zapre in pošlje obvestilo, ki odpre Worktide.

### Podatki in sinhronizacija

- **Datoteka:** podatki se po vsaki spremembi shranijo v `Application Support/Worktide/worktide.json` (`DayStore.Content`); na Macu je to v peskovniku (`~/Library/Containers/com.nacebertoncelj.worktide/Data/Library/…`).
- **iCloud:** `CloudSync` (`CKSyncEngine`), vsebnik `iCloud.com.nacebertoncelj.worktide`. Vsaka naloga (`Task`) in vsak projekt (`Project`) je svoj zapis; en zapis `State` nosi `focusStart` in `othersPlace`. Knjigovodstvo je v `sync.json` ob podatkih. Sveža namestitev, ki v iCloud najde plan, primere zamenja z njim.
- **Izklopljeno** je med enotnimi testi in pri zagonu z `-demo` (samo Debug, za posnetke zaslona).
- **Vsako novo polje ali vrsto zapisa je treba pred TestFlightom razmestiti iz Development v Production v CloudKit Console.** Brez tega produkcija zapis zavrne (napaka 12).
- **Debug in TestFlight sta ločena:** Debug buildi sinhronizirajo z razvojnim iCloud in hranijo podatke v `Application Support/Worktide-Debug`.

### Claude (MCP)

- **Worktide se upravlja iz Clauda (Nace, 2026-12-14).** `mcp/worktide-mcp.mjs` je MCP strežnik; zahteve piše kot datoteke v `claude/requests` ob podatkih, `ClaudeInbox` (samo Mac) jih izvede z `DayStore.answer` (`ClaudeCommands.swift`) in odgovori v `claude/replies`. Aplikacija na Macu mora biti odprta.
- Orodja: branje dneva, dodajanje, spreminjanje in brisanje nalog in projektov, začetek fokusa. Konca fokusa ni (izziv); v fokusu se naloge samo kljukajo in dodajajo (Nace, 2026-12-14).
- Izklopljeno med enotnimi testi in pri `-demo`.

### Testi

- **Enotni testi** (`Tests/`, Swift Testing) tečejo na Macu. Zažene jih `scripts/test-if-changed.sh`, kadar so se `Sources/`, `Tests/` ali `project.yml` spremenili po zadnjem uspešnem zagonu; kliče jo Stop hook, zato se seja ne more končati s padlimi testi.
- **UI testi telefona** (`UITests/`) tečejo v simulatorju; `ShieldOnDeviceTests` samo na pravem telefonu. Obnašanje tipkovnice in drsenja preverjaj z njimi, ne na pamet.

### Tipkovnica (Mac)

- ⌘N nova naloga, ⇧⌘N nov projekt, ⌘← / ⌘→ dan, ⌘T danes, ⌘, nastavitve.
- Meni Task: ↑ / ↓ izbira, ↩ preimenuj, ⌘↩ opravljeno, ⌘E urnik, ⌥⌘→ naslednji dan, ⌘⌫ izbriši.

### Nastavitve (Mac, ⌘,)

- Začetek in konec dneva, dolžina nove naloge, nedokončane naloge, videz (Dark / Light).
- Urnik se razširi, če je naloga zunaj izbranih ur.

## 4. Omejitve (iz Still Focused, veljajo tudi tu)

- iOS ob odklepu pokaže zadnjo odprto aplikacijo; samodejnega odpiranja ni.
- Zaslon lahko ostane prižgan, dokler je Worktide v ospredju (idle timer), a to porablja baterijo – telefon naj bo na polnilcu.
- Family Controls (Distribution) entitlement je za TestFlight/App Store treba posebej zaprositi pri Applu. Do odobritve deluje samo razvojni podpis (namestitev iz Xcoda).
- Simulator ne more odobriti Screen Time; fokus se tam vseeno začne. UI testi tečejo v simulatorju **brez iCloud** (npr. »Worktide UITest«), ker razvojni vsebnik iCloud vrne star fokus.
- Podrobnosti o Screen Time, Live Activity in orbu: `../Still_Focused/docs/ONBOARDING.md`.

## 5. Odprta vprašanja

1. Ali se okno na Macu v fokusu tudi umiri (zdaj se spremeni samo orb in gumb).
2. Kasneje: uvoz sestankov iz Apple Calendar, ponavljajoče se naloge, kaj se zgodi z nedokončanimi nalogami ob koncu dneva.

## 6. Seznam manjkajočega na Macu (UX pregled, 2026-11-10)

Točke 1–9 so narejene (2026-11-11). Ostalo, po pomembnosti; ko je točka narejena, jo izbriši.

10. Zamujene naloge in pretekli čas v urniku niso označeni.
11. Skok na datum in oznaka »Today / Tomorrow« v naslovu.
12. Stanje »vse opravljeno« in oznaka faze orba.
13. Hiter vnos iz menijske vrstice.
