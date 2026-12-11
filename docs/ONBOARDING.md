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
| Prikaz dneva | Na telefonu velik orb in pod njim **seznam razporejenih nalog** (ura, ime, kljukica) ter gumb »Start focus«. Postavitev (c) s cilji in cilji v celoti so odstranjeni (Nace, 2026-11-09): app naj ostane preprost. Na Macu ni navigacije; dneve menjajo puščice v glavi. |
| Orb | Brez obročev in števcev. **Vsaka obkljukana naloga premakne orb za eno fazo** (6 faz, nato znova od 1); odkljukanje ga vrne. Orb je vedno poln in svetel (brez zatemnjenega stanja mirovanja). Pas z orbom je bil v obeh temah črn (Nace, 2026-11-11); **od 2026-12-11 je na Macu v svetlem videzu svetel**; ob gumbu »End focus« v fokusu tiha oznaka »iPhone apps locked« (Nace, 2026-12-11), z vidnim robom, orb pa je tam narisan temno (»črnilo«); v poskusnih videzih Aurora je pas stekleni kot kartice (Nace, 2026-11-15: »banner visually same as cards«). Različica »po času, samo v fokusu« z 2026-11-09 je umaknjena (Nace, 2026-11-10). |
| Projekti in naloge | **Projekti so neobvezni (Nace, 2026-11-11):** naloga je lahko samostojna (`projectID == nil`). Samostojne naloge so pod tihim naslovom **»Others«** (`iconSubtle`, kot v Reminders) med projekti, na obeh napravah; njegovo mesto (`othersPlace`) se sinhronizira prek iCloud (zapis `State`), premika se z Move Up/Down, na Macu tudi z vlečenjem naslova (Nace, 2026-12-11). »Others« se pokaže, ko ima odprte naloge ali odprto polje. **Dodajanje (Nace, 2026-11-11, izbrana prva različica):** »Add task« je zadnja vrstica vsake kartice in se ob kliku spremeni v polje (Enter doda in ostane za naslednjo, »x« ali Esc zapre); gumb »New project« ob naslovu Tasks odpre kartico za ime projekta. Vlečenje premakne nalogo v projekt ali iz njega. **Projekt = skupina nalog** (npr. Gemini Bilje, Vilintra, Novacore Group; navadno ~3 naloge). **Naloga je najmanjša enota:** ima svoj gumb »narejeno« in v urniku svoj okvir. V urnik se prenese naloga, projekt ne. Na Macu je seznam vseh nalog po projektih, vse vrstice so enake; razporejena naloga ima desno začetek (»Start 9:00«), nerazporejena nima ničesar (Nace, 2026-11-11: okvir »No time« odstranjen; v urnik gre z vlečenjem, desnim klikom »Add to Schedule« ali ⌘E). Siva je samo opravljena naloga (Nace, 2026-11-09). **Obkljukane naloge gredo na dno seznama** (Nace, 2026-11-10). Vrstni red odprtih nalog je od 2026-11-11 ročen (glej §3). |
| Profili | **Ni profilov (Nace, 2026-12-01).** Worktide je samo za delovni dan; Work/Personal (2026-11-18) odstranjen, ker je razvodenil namen. Osebna opravila gredo po potrebi v navaden projekt. Stari podatki s `profileID` se naložijo na skupni seznam. |
| Prostor | Orb mora deliti zaslon s planom; postavitev premisliti, da plan ostane berljiv. |
| Zaklepanje aplikacij | Screen Time kot v Still Focused, **ročno z gumbom Start**. **v2 (2026-12-09, `docs/v2-design.md`):** zaklepanje je vklopljeno (zastavice `SCREEN_TIME` ni več); zaklep sledi sinhroniziranemu fokusu, zato zaklene tudi, ko fokus začne Mac. Aplikacije se izbirajo samo z **gumbom s ključavnico spodaj levo** (nastavitev na telefonu ni). Prvi »Start focus« enkrat vpraša za dostop in aplikacije (`hasAskedForApps`). **Konec fokusa na obeh napravah gre skozi izziv** »Connect 1 to 6« (iz Still Focused, `Sources/Shared/Challenge/`). |
| Mac | **Oboje:** navadno okno za načrtovanje in ikona v menijski vrstici za hiter vnos. Okno: brez navigacije, **pas z orbom na vrhu** (postavitev 3, Nace 2026-11-09): orb 134 px (20 % večji, Nace 2026-11-11), »X of Y tasks done«, gumb »Start focus on iPhone«; pod njim naloge in urnik. Naslova »Tasks« in »Schedule« sta nad karticama, ne v njih (Nace, 2026-11-10). |
| Design | Zasloni se oblikujejo v **Claude aplikaciji (Claude Design)**, ne v Figmi. Berna Design System od 2026-11-10 podpira tudi **macOS 15+** (dodano: `BernaFont.footnoteStrong` 13 semibold, `BernaSize.controlCompact` 28, velikost gumba `.compact`, hover na gumbih, Mac velikosti za `BernaSection`/`BernaRow`). V kodi vedno Berna komponente in **Berna pisava (Open Sans)** tudi na Macu (Nace, 2026-11-10); accent je moder (#2756D9 / #5B8CFF, `BernaTheme.worktide`). **Videz »Mist« (Nace, 2026-11-15):** steklene kartice in pas z orbom na rahlem sivo-modrem oblaku, na Macu in telefonu (Berna `BernaBackdrop` + `BernaGlassSurface`). Na telefonu orb nima kartice, lebdi na ozadju. Berna pravilo 4 je zato spremenjeno za vse Berna aplikacije (Nace, 2026-11-15): steklene kartice in ozadje vedno skupaj. |

## 3. Koda

- **Projekt:** `project.yml` (XcodeGen) → `xcodegen generate` → `Worktide.xcodeproj`. Tarča `WorktideMac` (macOS 15, SwiftUI), testi `WorktideTests` (Swift Testing).
- **`Sources/Shared`:** model in pravila dneva (`DayPlan`, `DayStore`), orb (`Orb/`, prenesen iz Still Focused; korake vodi `OrbStepper` po obkljukanih nalogah; `OrbView` za obe platformi), barve (`WorktideColors`). Uporabljata ga Mac in iPhone.
- **`Sources/iPhone` (2026-11-11):** tarča `WorktidePhone` (iOS 18, samo iPhone, pokončno), isti bundle id kot Mac (`com.nacebertoncelj.worktide`, en zapis v App Store). En zaslon `TodayView`: orb na črnem, »X of Y tasks done«, seznam **vseh** nalog dneva (kljukica, ime, projekt, ura pri razporejenih; predpostavka Claude, prej »samo razporejene«), gumb »Start focus« (glej Fokus). Brez okvirja okoli orba in brez števca (Nace, 2026-11-11). **Telefon je samo v temni temi** ne glede na nastavitev iPhona (Nace, 2026-11-15: »I only want to have dark mode«); Mac ostane v obeh temah. Urejanje: »Add task« kot zadnja vrstica, pritisk in držanje → Rename / Delete. Zaslon ostane prižgan, dokler je aplikacija v ospredju. Podatki se sinhronizirajo z Macom prek CloudKit. **Screen Time pride s prvo posodobitvijo** (Nace, 2026-11-13; prva različica gre v App Store brez zaklepanja): koda je v `FocusShield.swift` za zastavico `SCREEN_TIME`, vklop v `project.yml`. Zagonska animacija Ripple (privzeta v Berna od 2026-11-13), v Worktide iz delov znaka zaradi risanja kljukice (`WorktideLaunch.swift`), ikona 1024 px izrisana iz istega znaka (`Resources/Assets.xcassets`). Namestitev: `xcodebuild -scheme WorktidePhone -destination 'id=<telefon>' -allowProvisioningUpdates build`, nato `xcrun devicectl device install app`.
- **Telefon, projekti in kretnje (2026-11-16):** naloge so grupirane po projektih; postavitev **Sections** (Nace, 2026-12-01): ena kartica, imena projektov so naslovi v njej, »+« ob naslovu odpre polje za novo nalogo; Cards, Tabs in izbirnik odstranjeni, tudi v fokusu. Projekt se doda z »New project«, preimenuje in izbriše z držanjem na imenu. Naloga: dotik opravi, poteg v levo izbriše, držanje odpre meni, premik prsta iz tega stanja jo premika po seznamu. To nadomešča »pritisk in držanje → Rename / Delete« in vlečenje na drugo nalogo.
- **Telefon po UX pregledu (Nace, 2026-12-07, točke 1–4):**
  - **Razveljavitev:** obkljukana naloga ostane približno 1,6 s prečrtana, nato zapusti seznam. Namesto gumba fokusa se za 4 s pokaže »Done · Undo«, po brisanju pa »Task deleted · Undo«. Telefon ima svoj `UndoManager` za `DayStore`.
  - **Projekti:** projekt, ki ima vse današnje naloge opravljene, se skrije; projekt brez današnjih nalog ostane viden. Ko je vse opravljeno, se pod datumom pokaže »All done for today«.
  - **Naloge brez projekta:** so vedno na vrhu kartice, brez naslova (»No project« je odstranjen), in se končajo z vrstico »Add task«, ki je vedno vidna.
  - **Naslov:** ~~namesto »Tasks« je datum~~. **Odločeno (Nace, 2026-12-07): datuma ni; v fokusu orb iz svojih delcev izriše čas fokusa (B3).** Druge postavitve so še v konzoli Tweaks.
  - **Oznake ur:** razporejena nedokončana naloga ima ob uri modro oznako »Now« (je v teku) ali »Next« (prva naslednja, če nič ni v teku). Ura zamujene naloge je v opozorilni barvi; v fokusu so oznake sive.
  - **Orb:** približno tretjino manjši (`controlLarge × 3,5`), seznam se začne tik pod njim.
  - **Fokus je samo za kljukanje (Nace, 2026-12-07):** minimalističen videz ostane (črno, brez kartice, sivo). Ni dodajanja, »+«, menija, potega ne premikanja. Naslov kaže čas fokusa (»Focus · 0:42«), vrstice ostanejo enako visoke. To nadomešča »terciaren Add task v fokusu«.
  - **Zaklepanje aplikacij NE gre v prvo različico (Nace, 2026-12-08):** prva različica gre ven čim prej brez Screen Time (`SCREEN_TIME` ostane izklopljen); zaklepanje, pasica »Other apps stay locked while you’re in focus.« in konec fokusa z vzorcem pik pridejo s prvo posodobitvijo. To nadomešča odločitev z 2026-12-07. **Za v2 (2026-12-09) je to narejeno**; glej Zaklepanje aplikacij v §2.
- **Telefon: dodajanje in kretnje (Nace, 2026-12-08):**
  - **Seznam (2026-12-08, H2):** zunaj fokusa ima vsak projekt svojo kartico z belim naslovom nad njo; naloge brez projekta so na vrhu, na svoji kartici, **brez naslova**. V fokusu en seznam brez kartic. Spodaj na sredini »Start focus«. Konzole Tweaks ni več.
  - **Dodajanje:** vsak projekt se konča s tiho vrstico »Add task«. »+« spodaj desno ponudi »New Task« (naloga brez projekta, na vrh) in »New Project« (**nov projekt gre na vrh**). Gumba »New project« pod seznamom ni več.
  - **Naloga:** dotik kljukice odkljuka, dotik imena ga ureja; poteg levo »Delete«, poteg desno »Tomorrow« (dolg poteg izvede takoj, oboje z »Undo«); dolg pritisk nalogo dvigne (lebdi pod prstom, ostale se razmaknejo, kot v Reminders) za vlečenje, tudi v drug projekt; **menija ni**. V fokusu cela vrstica samo odkljuka.
  - **Naslov projekta:** dolg pritisk odpre meni Rename, Move Up, Move Down, Delete Project.
  - **Meniji na telefonu so vsi sistemski** (Nace, 2026-12-08, doslednost); ikone v meniju projekta so sive. Lastni `WorktideMenu` je samo na Macu. To na telefonu nadomešča odločitev 2026-11-16 »lasten meni, enak na obeh«.
  - **Kartice ostanejo tudi v fokusu, kot obrobe** (Nace, 2026-12-08): brez stekla in črt, naslovi enako veliki in sivi; v fokusu se pokažejo samo projekti z odprtimi nalogami. Prehod v fokus mora biti gladek (orb in ura ostaneta, kot sta); kako, se še izbira v Tweaks.
  - **»Add task« in njegov »+«** sta v `iconSubtle`, da imajo naloge pozornost (Nace, 2026-12-08).
- **Mac po telefonu (Nace, 2026-12-08):** fokus kot na telefonu (zaporedje, kartice in urnik kot obrobe, urnik ostane, samo kljukanje), čas v orbu, naloge brez projekta na vrhu brez naslova, nov projekt na vrh, tih »Add task«, opravljeni projekti se skrijejo. Mac ohrani svoj meni na desni klik in kompaktne mere.
- **Primeri (Nace, 2026-12-08):** na telefonu vrstica »These are examples · Clear«; na obeh napravah prva lastna naloga ali projekt počisti primere (tako jih prvi odgovor iCloud ne more pobrisati skupaj z uporabnikovimi).
- **Ikona za Mac (2026-12-08):** v formatu Icon Composer (`Resources/WorktideMac.icon`), ker macOS 26 starejše ikone postavi v sivo ploščico. Preverjaj z izrisom `NSWorkspace.icon(forFile:)`, ne z ogledom PNG.
- **UI testi telefona (2026-11-13):** tarča `WorktidePhoneUITests` (`UITests/`), teče v simulatorju s podpisom (`-allowProvisioningUpdates`). Obnašanje tipkovnice in drsenja preverjaj z njimi, ne na pamet.
- **Fokus (2026-11-13):** eno stanje (`DayStore.focusStart`), sinhronizirano; gumb na Macu in telefonu. Zunaj fokusa je orb miren, v fokusu 15 % večji in živ (`OrbView.isActive`, `focusGrowth`). Telefon v fokusu: črn zaslon, umirjen seznam, terciaren »Add task«; izbrane aplikacije so zaklenjene prek Screen Time (`FocusShield`, od v2), ob začetku pasica »Other apps stay locked while you’re in focus.«
- **Prvo vprašanje za zaklep (Nace, 2026-12-11):** iPhone vpraša za Screen Time in aplikacije ob prvem »Start focus« na telefonu **ali** ob prvem odprtju aplikacije, ko fokus teče z Maca (enkrat; nato samo prek gumba z zobnikom).
- **Videz na Macu (Nace, 2026-12-11):** temni je privzet; svetlega uporabnik izbere sam v Settings (Dark / Light). Ne sledi več sistemu; shranjen »system« se bere kot temni.
- **Sinhronizacija (2026-11-13):** CloudKit, `CloudSync` (`CKSyncEngine`), vsebnik `iCloud.com.nacebertoncelj.worktide`, zapis na nalogo/projekt + `state` za fokus; knjigovodstvo v `sync.json` ob podatkih. Med testi je izklopljena. **Vsako novo polje ali vrsto zapisa pred TestFlightom razmestiti iz Development v Production v CloudKit Console** (2026-12-11: `State.othersPlace` je manjkal, produkcija je zavračala zapis `state` z napako 12). Debug buildi hranijo podatke v `Application Support/Worktide-Debug` (razvojni iCloud), ločeno od TestFlighta.
- **`Sources/Mac`:** okno za načrtovanje (`PlanningView`: `FocusBand`, `TasksColumn`, `ScheduleColumn`), `OrbView`, `WorktideTheme` (accent in mere iz Berna tokenov).
- **Interakcije na Macu (2026-11-10):** desni klik na nalogo (opravljeno, urnik, izbriši), vlečenje nalog in okvirjev na urnik s predogledom, ⌘← / ⌘→ dan, ⌘T danes. Ime naloge se ureja na mestu: dvojni klik v seznamu ali »Rename« v meniju (Enter shrani, Esc prekliče). Okvir v urniku ima pod kazalcem ročaja na zgornjem in spodnjem robu: zgornji spremeni začetek, spodnji konec, po pol ure, najmanj pol ure (Nace, 2026-11-10). Med stolpcema nalog in urnika je ročaj, viden samo pod kazalcem: vlečenje spremeni širino stolpcev (shrani se v nastavitve aplikacije). **Privzeto sta stolpca enako široka**; blizu sredine se ročaj prime nanjo (16 pt), dvojni klik vrne na sredino (Nace, 2026-11-10). **Ozko okno (Nace, 2026-11-16):** ko za dva stolpca ni prostora, gre urnik pod naloge in ročaja ni. Nad vsem klikljivim je kazalec roka (`bernaClickPointer()` iz Berna paketa; Nace, 2026-11-11). Gibanje samo z `BernaMotion` (`fast` za hover in pritisk, `standard` za vsebino); Reduce Motion izklopi gibanje v `PlanningView`.
- **Podatki:** shranijo se po vsaki spremembi v `Application Support/Worktide/worktide.json` (na Macu od 2026-11-16 v peskovniku: `~/Library/Containers/com.nacebertoncelj.worktide/Data/Library/…`) (JSON, `DayStore.Content`). Prvi zagon pokaže razlagalne primere z gumbom »Clear examples«. iCloud pride z iPhone aplikacijo.
- **Razveljavi:** vsaka sprememba gre skozi `DayStore.change` in je korak za ⌘Z / ⇧⌘Z (cel posnetek vsebine).
- **Dnevi:** naloga pripada dnevu. Nedokončane naloge prejšnjih dni se ob zagonu ali novem dnevu premaknejo na danes **brez ure** (nastavitev, privzeto vključeno). »Move to Next Day« / »Move to Today« v meniju naloge, prav tako brez ure. (Predpostavka Claude, potrdi: ura se ne prenese.)
- **Vrstni red nalog je ročen** (vlečenje v seznamu, tudi med projekti); obkljukane so na dnu. To nadomešča pravilo »po uri, nerazporejene zadnje« z 2026-11-09 (Nace, 2026-11-11: »do all 1–9«).
- **Prekrivanje:** naloge ob istem času stojijo v urniku ena ob drugi (`DayPlan.columns`).
- **Projekti:** preimenuj (dvojni klik ali meni), gor/dol, izbriši (z nalogami na vseh dnevih; vpraša, če ima naloge).
- **Tipkovnica (meni Task):** ⌘N naloga, ⇧⌘N projekt, ↑/↓ izbira, ↩ preimenuj, ⌘↩ opravljeno, ⌘E urnik, ⌥⌘→ naslednji dan, ⌘⌫ izbriši.
- **Nastavitve (⌘,):** začetek in konec dneva, dolžina nove naloge, nedokončane naloge, videz. Urnik se razširi, če je naloga zunaj izbranih ur.
- **Do App Store manjka (2026-11-16):** objava CloudKit sheme v produkcijo, zapis v App Store Connect, posnetki zaslona, objava politike zasebnosti (`../apps-legal/worktide/`, napisana, ne objavljena), TestFlight in oddaja. Narejeno 2026-11-16: Mac App Sandbox s selitvijo podatkov (`Resources/container-migration.plist`), Mac ikona, različica 1.0.
- **Še ni narejeno na Macu:** ikona v menijski vrstici, zagonska animacija Berna (ni logotipa), gumb »Start focus on iPhone« je onemogočen do iPhone aplikacije.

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
