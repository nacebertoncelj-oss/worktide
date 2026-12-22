# Worktide — dnevnik sej (najnovejša na vrhu)

## 2026-12-22 (51) — aktivna naloga samo »Soft tint«, ura pod imenom, ura od–do tudi na Macu

- Nace izbral »Soft tint« in »Below«. Ostali slogi (Grey, Soft, Soft edge, Soft accent), izbiri »Active task« in »Task time« v Tweaks, postavitev »Right« in barva `accentEdgeSoft` so izbrisani; `ActiveTaskStyle`, `TaskTimePlacement` in oznaka »Now« na modri oznaki ne obstajajo več. Stari shranjeni vrednosti (`activeTask`, `taskTime`) se ne bereta več. Tweaks je zdaj samo v Debug buildu (»Load test day«).
- Mac: vrstica naloge kaže namesto »Start 09:00« začetek in konec (»10:00–10:45«), v teku danes »Now 10:00–10:45«; na istem mestu in v isti oznaki kot prej, velikost `caption`. Skupni zapis `DayPlan.timeRange` (test `timeRange`). Pas fokusa nespremenjen.
- Preverjeno: Mac build in testi (`scripts/test-if-changed.sh`), Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz na zaslonu (Mac vrstica z daljšo oznako v ozkem stolpcu).

## 2026-12-22 (50) — Tweaks »Active task«: pet slogov poudarka aktivne naloge

- Nace: všeč mu je bil Hero 1 · Soft, ne pa velik naslov in naloga zunaj projekta. Nov Tweaks »Active task« (`@AppStorage("activeTask")`, `ActiveTaskStyle`), velja samo za aktivno vrstico, pisava enaka kot drugje:
  - Grey: sivo polnilo čez vso vrstico (kot v seji 49), »Now« sivo.
  - Soft (privzeto): rahla modra podlaga in mehak moder rob, »Now« na modri oznaki.
  - Soft tint: samo rahla modra podlaga, »Now« modro.
  - Soft edge: samo mehak moder rob, »Now« na modri oznaki.
  - Soft accent: rahla modra podlaga in kratka modra črta (2 pt, zaobljena) levo v vrstici, »Now« modro.
- Podlaga in rob pri Soft slogih sta za `BernaSpacing.sm` znotraj vrstice z vseh strani, polmer `BernaRadius.concentric(in: xxl, inset: sm)`, zato se ne dotakneta vogalov kartice ne črt med vrsticami (te so v fokusu skrite). Vrnjeni barvi `WorktideColor.accentTintFaint` in `accentEdgeSoft`; ime je v vseh svetlo.
- Preverjeno: Mac testi (`scripts/test-if-changed.sh`), Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz na zaslonu (Right/Below, dolgi naslovi, prva/srednja/zadnja vrstica, Others); po kodi so vsi primeri pokriti z istim notranjim odmikom.

## 2026-12-22 (49) — aktivna naloga poudarjena na mestu, projekt na vrh, ura od–do

- Nace: hero kartice niso dobre; poudarjena naj bo naloga, ne projekt, ker ima projekt več nalog. Hero 1/2/3, `FocusHeroCard`, `FocusHighlight` in Tweaks »Focus highlight« so izbrisani (tudi barve `accentTintFaint`, `accentEdgeSoft`, `edgeBright`). Nobena naloga ne gre več iz svojega seznama.
- Aktivna naloga (v fokusu, danes, v urniku zdaj; ob prekrivanju prva; obkljukana ostane aktivna, dokler ne zapusti seznama) ima v vrstici ime v `textPrimary` (ostale v fokusu `textSecondary`) in polnilo `BernaColor.fill` čez vso vrstico; velikost pisave ista. Pravilo v `DayStore.activeTask(at:staying:)`.
- Pravilo: v fokusu gre projekt aktivne naloge (ali »Others«) na vrh seznama, ostali ohranijo vrstni red; brez aktivne naloge navaden vrstni red (`shownGroups(active:)`). Test `inFocusTheActiveTasksGroupGoesFirst`. Testni dan ima zdaj projekte v vrstnem redu Devleet, Personal, Vilintra, da se pravilo vidi.
- Ura: vsaka razporejena vrstica na telefonu kaže »10:00–10:45« (pomišljaj, 24-urni zapis kot prej), aktivna »Now 10:00–10:45«; nerazporejena nič. Tweaks »Task time«: Below (privzeto; ura pod imenom, `footnote`) ali Right (desno, kot prej, `subheadline`). Konzola Tweaks je še vedno samo v fokusu; izbira velja tudi zunaj fokusa.
- Preverjeno: Mac testi (`scripts/test-if-changed.sh`), Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz (dolgi naslovi pri Right, polnilo); Nace pritisne »Load test day« v fokusu.

## 2026-12-22 (48) — testni dan: trije Vilintra taski, poudarjen samo trenutni

- Nace: pokriti je treba primer, ko ima projekt trenutne naloge tri naloge v fokusu, poudarjena pa je samo ena. »Load test day« ima zdaj v projektu Vilintra točno tri naloge: trenutno (»Finish the signing step …«, zdaj) in dve kasneje (»Fix the table spacing in Files«, »Rename Retire to Archive in the document menu«). Opravljena naloga je zdaj pri Devleet (»Reply to Mark about the offer«). Devleet ima 3 naloge (1 opravljena), Personal 2, Others 1; vse zaporedno, nič čez polnoč. Test v `DayStoreTests` preveri še, da ima projekt trenutne naloge tri naloge.
- Pregled kode: pri Original ostanejo vse tri v kartici Vilintra, trenutna ima samo oznako »Now« pri uri kot vsaka vrstica. Pri Hero 1/2/3 gre trenutna na hero kartico (z imenom projekta nad njo), drugi dve ostaneta v kartici Vilintra pod naslovom projekta; nobena naloga ni podvojena. Ime »Vilintra« je tako dvakrat: na hero kartici in nad seznamom.
- Preverjeno: Mac testi uspejo, Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz (Nace pritisne »Load test day« in pogleda).

## 2026-12-22 (47) — »Original« v Tweaks za primerjavo

- Nace: poleg treh hero kartic želi videti fokus brez sprememb. Tweaks »Focus highlight« ima zdaj prvo možnost »Original«: naloga, ki je na urniku zdaj, ostane v seznamu svojega projekta kot vse druge vrstice, brez hero kartice in brez poudarka (kot pred commitom 461c3b1). `currentTask` pri tej izbiri ne vrne naloge. Privzeto ostane Hero 1; hero različice niso spremenjene.
- Preverjeno: Mac testi uspejo, Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz (Nace pogleda na telefonu).

## 2026-12-22 (46) — hero kartica brez večjega naslova

- Nace: naloga na hero kartici ne sme biti večja od ostalih. Kljukica, naslov in »Now« z uro so zdaj isti kot v vrstici v fokusu: skupna `TaskCheck`, `TaskTime`, `TodayTaskRow.titleFont` in `titleColor` (izločeno iz `TodayTaskRow`, obnašanje vrstice enako). Ura je kot v vrstici desno od naslova, ne več pod njim. Ime projekta nad nalogo ostane (manjše od naslova).
- Hero 1/2/3 se zdaj razlikujejo samo po podlagi in robu kartice; »Now« ni več na modri oznaki (Hero 1) ali modro (Hero 2), ampak sivo kot v vrstici. Naslov je v fokusu siv kot v vrsticah.
- Preverjeno: Mac testi uspejo, Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz (Nace pogleda na telefonu).

## 2026-12-22 (45) — trenutna naloga v fokusu: tri mehkejše hero kartice

- Nace: hero kartica mu je všeč, a je poudarka preveč. Možnosti B (In place) in C (Timer) sta izbrisani (tudi `FocusTimerTitle`, `NowPill`, »Up next« in `isCurrent` / `isCompact` v `TodayTaskRow`); logika kljukice `TodayList.toggle` ostane.
- Tweaks »Focus highlight« ima zdaj tri različice iste kartice (postavitev in vsebina enaki), vsaka z manj poudarka: Hero 1 · Soft (privzeto; brez sija, rahla modra podlaga, mehak moder rob, modra oznaka »Now«), Hero 2 · Subtle (navadno steklo, rob malo svetlejši, »Now« modro besedilo brez podlage), Hero 3 · Minimal (samo obroba kot kartice projektov v fokusu, »Now« sivo). Nove barve v `WorktideColor`: `accentTintFaint`, `accentEdgeSoft`, `edgeBright`.
- Nove vrednosti v `@AppStorage("focusHighlight")`; stara izbira (hero, inPlace, timer) se ne prebere in pade na privzeto Hero 1.
- Odstopanje: »enak slog kot seznami« pri Hero 3 pomeni obrobo brez stekla, ker so seznami v fokusu samo obrobe.
- Preverjeno: testi uspejo, Debug build za telefon, nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: videz (Nace pogleda na telefonu).

## 2026-12-22 (44) — testni dan na telefonu (Debug)

- Nace ni mogel preizkusiti poudarka v fokusu: Debug build na telefonu sinhronizira z razvojnim iCloudom (in ima svojo mapo `Worktide-Debug`), Mac (TestFlight 9) s produkcijskim, zato telefon ni imel njegovega plana. Po njegovi odločitvi telefon ostane na ločenih podatkih.
- Nov gumb v Tweaks (samo Debug, v fokusu): »Test data« → »Load test day«. Plan zamenja z realnim dnem okoli trenutne ure: Vilintra, Devleet, Personal in »Others«, 9 nalog, vse na urniku zaporedno; ena opravljena, ena »zdaj« (začela se je pol ure pred trenutnim polurnim terminom), ostale kasneje danes, nič čez polnoč. Ponoven pritisk ga postavi znova glede na uro. `DayStore.loadTestDay` / `testDay`, test v `DayStoreTests`.
- »Ne morem razporediti nalog«: telefon nima urejanja urnika (dan se načrtuje na Macu, ONBOARDING §1); to ni napaka zadnjega commita. Testni dan je zato že razporejen.
- Preverjeno: testi uspejo, Debug build za telefon (razvojni iCloud), nameščen in zagnan na Nacetovem iPhonu. Ni preverjeno: gumb in videz na telefonu (Nace pritisne sam).

## 2026-12-22 (43) — tri možnosti za trenutno nalogo v fokusu (Tweaks)

- Nace: v fokusu naj bo naloga, ki je na urniku zdaj, poudarjena; pripravi tri različice, izbere eno. Na telefonu je zdaj konzola Tweaks (spodaj desno, samo v fokusu, kjer ni »+«) s skupino »Focus highlight«: A · Hero card (privzeto), B · In place, C · Timer. Izbira je shranjena v `@AppStorage("focusHighlight")`.
- A: naloga gre iz seznama na svojo večjo stekleno kartico pod orbom (projekt, velik naslov, »Now« in ura, mehak modri odsev). B: naloga ostane v svojem seznamu, vrstica dobi modro podlago, rob in oznako »Now«. C: velik sredinski naslov pod orbom, pod njim »Up next« in nižje vrstice.
- Brez naloge zdaj so vse tri enake kot prej; projekt, ki ima samo trenutno nalogo, pri A in C izgine iz seznamov. Logika kljukice je premaknjena v `TodayList.toggle`, da jo uporabljajo tudi nove kartice. Mac ni spremenjen (ima svoj `FocusBand`).
- Preverjeno: build za telefon, nameščeno in zagnano na Nacetovem iPhonu, Mac testi uspejo. Ni preverjeno: videz (Nace pogleda na telefonu).

## 2026-12-14 (42) — čiščenje kode brez spremembe obnašanja

- Eno pravilo za skupine: `DayStore.shownGroups` / `showsGroup` (`DayStoreGroups.swift`) odloča, katere skupine so na zaslonu in v kakšnem vrstnem redu. Uporabljajo ga seznam na Macu (`TasksColumn`), seznam na telefonu (`TodayView`), `isShown` in Move Up / Down (`neighbourGroup`); prej je bilo zapisano na štirih mestih.
- Testi: `Tests/CloudSyncTests.swift` (18 novih: kaj je v zapisu, branje prejetega zapisa, kaj se pošlje, zlivanje sprememb z druge naprave) in 15 novih v `DayStoreTests` (pravilo skupin, urnik: prosti termin, spust na urnik, razširitev ur, premik na danes). Za teste so v `CloudSync` majhni statični šivi (`write`, `read`, `changes`, `firstUpload`); potek sinhronizacije je enak.
- Velike datoteke razdeljene, koda samo premaknjena: `TodayView.swift` (1354 → 396 vrstic, 7 novih datotek), `TasksColumn.swift` (687 → 151, 5 novih), `DayStore.swift` (690 → 572; `DayStoreContent`, `DayStoreGroups`, `DayStoreExamples`).
- Odstopanja: tipi, ki jih zdaj rabi druga datoteka, niso več `private` (drugače se ne prevede). `DayStore.swift` se ne da razdeliti naprej, ne da bi `change`, `save` in nastavljanje `content` nehali biti `private`. Obravnava napak pri pošiljanju (`CloudSync.sent`) ostaja brez testa: rabi dogodke `CKSyncEngine`.
- Izpuščeno: enotna obravnava Reduce Motion. Ni mehanska: Mac jo ugasne na enem mestu (`.transaction` v `PlanningView`), telefon po pogledih z `@Environment`, razred `TodayList` pa okolja ne more brati (`phoneMotion`). Poenotenje bi spremenilo obnašanje ali pustilo dva načina.
- Delano v ločenem delovnem drevesu (`../Worktide-cleanup`, odstranjeno), ker je v glavni mapi hkrati tekla seja 41.
- Preverjeno: 99 testov uspe; shema `WorktidePhone` se prevede; po delitvi so vrstice starih in novih datotek enake. Ni preverjeno: aplikacija na Macu in telefonu (Nace preizkusi ročno), UI testi telefona.

## 2026-12-14 (41) — Worktide se upravlja iz Clauda (MCP)

- Nace: Worktide naj se upravlja iz Clauda, kot Figma. Narejeno: MCP strežnik `mcp/worktide-mcp.mjs` (Node, brez odvisnosti) in nabiralnik v aplikaciji za Mac (`ClaudeInbox`, `ClaudeCommands`). Strežnik vsako zahtevo zapiše kot datoteko v `Application Support/Worktide/claude/requests`, aplikacija jo izvede z istimi dejanji kot okno (shrani, sinhronizira, korak razveljavitve) in odgovori v `claude/replies`.
- Orodja: `get_plan`, `add_task`, `update_task`, `delete_task`, `add_project`, `rename_project`, `delete_project`, `start_focus`.
- Odločitve: fokusa Claude ne more končati, konec gre skozi izziv (Nace potrdil); v fokusu lahko Claude naloge kljuka in dodaja, drugega ne (Nace); gre v drugo različico (1.1) po testu v TestFlightu (Nace). Predpostavki Claude: datoteke namesto omrežnih vrat (brez nove pravice v peskovniku, brez odprtih vrat); aplikacija mora biti odprta, strežnik je ne zažene.
- Nace: spremembe brez oblikovanja naj Claude po nalaganju v TestFlight namesti in preveri sam. TestFlight na Macu se upravlja s pravimi kliki (CGEvent); kliki prek Accessibility v njem ne primejo.
- `DayStore`: `addTask` sprejme dan in vrne id, nov `setTime`.
- Strežnik je registriran v Claude Code za vse projekte (`claude mcp add -s user worktide`). `WORKTIDE_FOLDER=Worktide-Debug` ga usmeri na Debug build.
- Preverjeno: 66 testov uspe (9 novih); Debug build na Macu prek strežnika: branje plana, nov projekt, nova naloga ob 15:00, napaka za neznan projekt, brisanje projekta.
- Build 9 nameščen iz TestFlighta (Claude sam) in preverjen na pravem planu: branje, nova naloga ob 20:00, preimenovanje, kljukica, brisanje; testna naloga odstranjena. Ni preverjeno: klic orodij iz nove seje Clauda in dodajanje v fokusu na pravi aplikaciji.
- Prijatelji so v zunanji skupini »Public«; ta dobi build samo, ko ga kdo doda ročno. Claude nalaga samo za notranjo skupino »Nace« in v »Public« ne dodaja ničesar brez Nacetove besede.
- Build 8 in nato 9 (dodajanje v fokusu) samo za Mac (1.1) arhivirana in naložena v App Store Connect (»Upload succeeded«); iPhone ostane na 7.
- Spodrsljaj: med preverjanjem različice se je za približno 80 s zagnala druga kopija prave aplikacije; ustavljena, podatki nespremenjeni.

## 2026-12-13 (40) — pregled kode, dva popravka, ONBOARDING §3 na novo

- Pregled kode (neodvisen agent): koda je urejena, brez mrtve kode in točk sesutja; največja težava je bil zastarel ONBOARDING §3.
- Popravljeno: ↑/↓ na Macu zdaj sledi vrstnemu redu na zaslonu, tudi ko je »Others« premaknjen navzdol (`listedTasks` uporablja `groupOrder`); polje za novo nalogo se po čiščenju primerov preseli v »Others«, zato bližnjice na Macu ostanejo vklopljene. Za vsak popravek test, ki je prej padel.
- ONBOARDING §3 je napisan na novo kot sedanje stanje, po področjih; v tabeli §2 popravljena štiri zastarela dejstva. Zgodovina ostane tukaj.
- Preverjeno: 57 testov uspe; trditve novega §3 vzorčno preverjene v kodi. Ni preverjeno: popravka v sami aplikaciji na Macu.
- Odprto (Nace odloči): zastarela mesta v §1, §2, §4, §5, §6; večje čiščenje (eno pravilo vidnosti skupin, testi za `CloudSync`, delitev velikih datotek).

## 2026-12-13 (39) — testi se zaženejo sami

- Nace: testi naj tečejo vsakič, ne samo, ko se Claude spomni. Dodano: `scripts/test-if-changed.sh` (zažene Mac teste, če so se `Sources/`, `Tests/` ali `project.yml` spremenili od zadnjega uspešnega zagona) in Stop hook v `.claude/settings.json`, ki seje ne pusti končati, dokler testi padajo (po treh zaporednih neuspehih jo spusti z opozorilom). `.claude/settings.json` je zdaj v repozitoriju; pravilo 6 v CLAUDE.md.
- Preverjeno: 55 testov uspe; brez sprememb se skripta konča takoj; namerno pokvarjen test vrne izhod 2 z imenom testa; po popravku spet uspe.
- Ni preverjeno: da hook res sproži aplikacija ob koncu seje (velja šele v novi seji v tej mapi).

## 2026-12-13 (38) — slika 4 na novi pokončni fotografiji

- Nace: fotografija na sliki 4 naj bo večja, manj praznega belega prostora. Naredil je novo pokončno fotografijo (Mac + iPhone na stojalu, zelena zaslona); slika 4 je zdaj fotografija čez celo sliko z belim napisom, oznako iCloud in lokom, brez treh alinej.
- Preverjeno: obe velikosti izvoženi, zaslona in miza pregledana povečano (zelen odsev na mizi odstranjen). Čaka Naceta: pregled.

## 2026-12-13 (37) — popravki slik 3 in 6

- Slika 6: krogci so bili narisani čez zamegljen prst; zdaj je prst pred zaslonom. Slika 3: palec je zakrival »Back to«, noht je bil delno prosojen; telefon premaknjen pod palec, gumb je cel, palec neprosojen.
- Slika 4: podnapis ostane iz 1.0 (namenoma, da zaklepanje ni na treh slikah zapored); dogovorjeni »Start focus on the Mac and your phone locks too.« je na Mac 01.
- Preverjeno: obe velikosti izvoženi, povečave robov pregledane. Čaka Naceta: pregled.

## 2026-12-11 (36) — slike za iPhone s fotografijami

- Nace: bež slike s samim telefonom so dolgočasne, zaklepanje ne sme biti glavno, prva slika naj pokaže orb v fokusu. Nov nabor 1–6 v `docs/app-store/v1.1/` (obe velikosti): miza z orbom, seznam pred zamegljeno sobo, ščit v roki, dva zaslona, orb, izziv s prstom. Opis in napisi v APP-STORE.md.
- Preverjeno: velikosti 1320 × 2868 in 1206 × 2622, slike pregledane (cel nabor in povečani robovi zaslonov). Slike za Mac nespremenjene.
- Čaka Naceta: pregled; po želji nove fotografije (bližnji posnetek za sliko 1, roka brez palca čez gumb za sliko 3).

## 2026-12-11 (35) — slike za App Store 1.1

- iPhone 4–6 in Mac 01–04 pripravljene v `docs/app-store/v1.1/` (glej APP-STORE.md). Demo: dodana opravljena naloga (2 od 9, kot v 1.0) in ura oznak 10:15 v `-demo` (samo DEBUG).
- Čaka Naceta: pregled slik pred oddajo 1.1.

## 2026-12-11 (34) — oznaka zaklepanja na Macu, temni videz privzet

- Trije videzi obvestila o zaklepanju iPhona (A podnapis, B tiha oznaka, C spuščeno obvestilo); Nace je izbral B: »iPhone apps locked« z ikono levo od »End focus«, ves čas fokusa. Časovno obvestilo in poskusna koda odstranjena.
- Videz: temni privzet, v Settings samo Dark / Light (brez »System«).
- Orb v pasu: Nace ga je pogledal, ostane, kot je.
- Shema CloudKit razmeščena v Production (Nace). Fokus z Maca zdaj pride na iPhone ✓.
- iPhone ni zaklenil ničesar: TestFlight namestitev še nikoli ni vprašala za Screen Time in aplikacije (vpraša samo prvi »Start focus« na telefonu). Nace: telefon naj vpraša tudi, ko fokus pride z Maca. Narejeno: ob odprtju aplikacije v fokusu brez izbranih aplikacij enkrat vpraša za dostop in izbor, zaklep velja takoj.
- Build 7 (iPhone + Mac) naložen v TestFlight. iPhone ga ni dobil, ker je TestFlight na telefonu na drugem Apple ID (nbertoncelj@…), ki vabila v interno skupino »Nace« še ni sprejel; Nace ga je sprejel.
- Test builda 7 na obeh napravah: fokus z Maca pride na iPhone ✓, Spotify pokaže »You’re in focus« ✓, oznaka »iPhone apps locked« na Macu ✓, premik »Others« na Macu se pokaže na iPhonu ✓. Testna naloga izbrisana, vrstni red vrnjen.
- Ni preverjeno: vprašanje za aplikacije, ko fokus pride z Maca (Nace je aplikacije že izbral na telefonu).

## 2026-12-11 (33) — test builda 6 na obeh napravah

- Mac (TestFlight 6, upravljan prek Accessibility): obvestilo ob začetku fokusa ✓, izziv »End focus?« s potegom 1–6 konča fokus ✓, svetli pas z orbom v »črnilu« ✓.
- iPhone (TestFlight 6, upravljan z začasnim UI testom brez zamenjave aplikacije): fokus z Maca v 60 s ni prišel ✗; seznama na napravah se razlikujeta (telefon: Worktide, Vilintra, Sumi, Estilia; Mac: Others, Worktide, Vilintra, Novacore group …) ✗.
- Vzrok (verjeten): Debug buildi (UI testi, Debug kopija na Macu) sinhronizirajo z razvojnim okoljem iCloud, TestFlight s produkcijskim, a si delijo isti `sync.json` in `worktide.json` v vsebniku aplikacije; stanja so se pomešala. Potrjeno s podpisom: Debug `aps-environment` development, TestFlight Production.
- Nace je izbral seznam z iPhona. Mac ponastavljen (stari datoteki varnostno v `build/backup-2026-12-11/`, tam tudi kopija podatkov iPhona); po zagonu je iz iClouda dobil Worktide, Vilintra, Sumi, Estilia ✓.
- Popravek: Debug buildi hranijo podatke in sinhronizacijo v `Application Support/Worktide-Debug`, ločeno od TestFlighta. 55 testov ✓.
- Pravi vzrok, da fokus ne pride na iPhone: iCloud zavrne shranjevanje zapisa `state` z napako CKError 12 (invalid arguments). Polje `othersPlace` (novo v buildu 6) ni v produkcijski shemi CloudKit. Brez tega ne deluje sinhronizacija fokusa in mesta »Others« v TestFlightu (in ne bi v App Storu).
- Rešitev: v CloudKit Console razmestiti shemo iz Development v Production (State.othersPlace, INT64). Potem na Macu znova začeti fokus. Nov build ni potreben.
- Pravilo za naprej: vsako novo polje v CloudKit pred TestFlightom razmestiti v Production.

## 2026-12-11 (32) — build 6 naložen

- 1.1 (6): arhivi Release za iPhone (z obema razširitvama, verzije 6 preverjene) in Mac; oba naložena v App Store Connect (»Upload succeeded«, v obdelavi).
- Ni preverjeno: build 6 v TestFlightu in ročni test na obeh napravah.

## 2026-12-11 (31) — svetli videz na Macu: Nacetove izbire

- Pas z orbom v svetlem videzu svetel (temen tekst) s tankim robom `BernaColor.border`; orb v svetlem videzu nariše »črnilo« (temni odtenki, prekrivanje namesto seštevanja svetlobe; `isInk` v `OrbView`, nov par cevovodov v `OrbRenderer`).
- Ozadje okna v svetlem videzu na Macu malo temnejše (`BernaColor.backdrop`). »Add task« v `textTertiary` (med prejšnjo bledo in sivo). Naslov projekta brez spremembe kazalca (vlečenje ostane). Ročke ≡ vedno vidne, meni »…« nespremenjen.
- Gumb »New project« ostane kot je (Nace izbral »Now«); poskusi in stikala v Nastavitvah odstranjeni.
- Preverjeno: Mac 55 ✓, iPhone build ✓, posnetek okna v svetlem videzu pregledan. Ni preverjeno: orb v fokusu in na višjih stopnjah v svetlem videzu.

## 2026-12-11 (30) — poskusi za svetli videz na Macu

- V svetlem videzu sta bila pas z orbom (bel tekst na svetlem steklu) in »Add task« skoraj nevidna. V Nastavitvah na Macu »Trial: light look« s stikali: Orb band (Now / Black / Light z orbom na črni ploščici), Card edge (Now / Border / Shadow / Darker), Add task (Now / Blue + / Grey), Project menu (Blue / Grey), Drag grips (Always / On hover). Vse začasno v `Sources/Mac/LightTrial.swift`.
- Preverjeno: Mac 55 ✓, build za Mac in iPhone ✓. Ni preverjeno: videz (Nace izbere v aplikaciji).

## 2026-12-11 (29) — Mac poravnan s telefonom

- Mac: »Others« z mestom med projekti (sinhronizirano prek zapisa `State`, tudi telefon zdaj bere sinhronizirano vrednost), Move Up/Down mimo »Others«, vlečenje naslova projekta premakne kartico, obkljukana naloga ostane ~1,6 s; v fokusu sive kljukice, črta »zdaj« in okvir »zdaj«; izziv v videzu A; ob vsakem začetku fokusa 7 s obvestilo »Your iPhone apps stay locked while you’re in focus.«.
- Poskus (začasno): v Nastavitvah na Macu »New project button« Button / Round + (okrogel »+« na steklu z menijem New Task / New Project).
- `-demo` tudi na Macu (lastne nastavitve, brez sinhronizacije). `projectStep` in `moveProject` zamenjana z `groupOrder`, `moveGroup`, `neighbourGroup`.
- Preverjeno: Mac 55 ✓ (nov test za »Others«), iPhone build ✓. Ni preverjeno: videz na Macu (posnetek ni uspel, ker je tekla prava aplikacija) in vlečenje naslova v živo.

## 2026-12-11 (28) — slike 1–3 v slogu 1.0

- Nace: slike z AI fotografijami so bile zamaknjene in v drugem slogu. Nove so v slogu 1.0 (bež ozadje, narisan telefon); okvir izmerjen na sliki 1.0 in preverjen s primerjavo slikovnih točk (rob, polmer, senca, spodnji rez), vogali pregledani povečani.
- Seznam in izziv iz simulatorja 6,9" (ista velikost kot 1.0); ščit z iPhona. `-demo` zdaj nastavi fokus na 0:42 in pokaže obvestilo brez Screen Time (samo DEBUG).
- Preverjeno: Mac 54 ✓, iPhone build ✓, slike pregledane. Odprto: slika 4 je še iz 1.0 (brez »Others«).

## 2026-12-10 (27) — App Store 1.1: besedila in slike 1–3

- `APP-STORE.md`: razdelek za 1.1 (podnaslov, promocijsko besedilo, opis s »FOCUS THAT LOCKS«, ključne besede, What's New, opomba za pregled o Family Controls, napisi 1–6, pozivi za fotografije).
- Slike 1–3 v `docs/app-store/v1.1/` (6,9" in 6,3"): Nacetove AI fotografije z zelenim zaslonom + pravi posnetki (ščit in seznam z obvestilom z iPhona, izziv iz simulatorja).
- Koda (samo DEBUG): `-demo` (izmišljen dan v pomnilniku, brez sinhronizacije) in `-demoChallenge N` (izziv z že povezanimi N krogi).
- Preverjeno: Mac 54 ✓, iPhone build ✓, slike pregledane. Ni preverjeno: sliki 4–6 in Mac 01 za 1.1 (še stare).

## 2026-12-10 (26) — vsi avtomatski testi na kodi builda 5

- Build 5 za iOS in macOS je v TestFlightu (Nace preveril).
- Testi: Mac 54 ✓, iPhone UI na simulatorju 4/4 ✓ (sveža namestitev), `ShieldOnDeviceTests` na Nacetovem iPhonu ✓ (po popravku testa: »Back to work« ima dva zadetka, zdaj `firstMatch`). Test na telefonu namesti Debug različico čez TestFlight.
- Ni preverjeno: build 5 iz TestFlighta ročno (Release, z Distribution podpisom).

## 2026-12-10 (25) — Family Controls (Distribution), build 5 naložen

- Apple je Family Controls (Distribution) že odobril (za ekipo); Nace ga je vklopil za `worktide`, `worktide.shield`, `worktide.shieldaction`.
- 1.1 (5): arhiva Release za iPhone (z obema razširitvama, verzije preverjene) in Mac; upload v App Store Connect za oba (napredek do 100 % za iPhone, do 81 % viden za Mac; končno sporočilo ni bilo zajeto). Ni preverjeno: build 5 v TestFlightu.

## 2026-12-10 (24) — izziv: mehak odhod

- Po šesti številki zaslon izziva počasi zbledi nad seznamom (`BernaMotion.calm`, rahlo povečanje), nato se cover zapre brez drsenja in fokus se konča z običajnim zaporedjem (Nace: gladkeje). Reduce Motion: takoj. Cover ima prozorno ozadje (`presentationBackground(.clear)`).
- Testi: iPhone UI 4/4 ✓; nameščeno na Nacetov iPhone. Ni preverjeno: animacija sama (poteze skozi šest točk test ne zna narisati).

## 2026-12-10 (23) — izziv: krogi spodaj

- Nace: krogi so glavno dejanje, zato so najnižji (dosegljivi s palcem); plošča je polovica višine zaslona (prej ves preostali prostor, okoli petino manj). »Keep focusing« je spet gumb × zgoraj levo. Naslov, podnapis in napredek so na sredini prostora nad krogi. Napredek je večji (`xxl` × `sm`), z rahlim sijem in zadnja črtica malo večja.
- Testi: iPhone UI 4/4 ✓ (sveža namestitev); posnetek na simulatorju pregledan; nameščeno na Nacetov iPhone.

## 2026-12-10 (22) — izziv: izbrana različica A, ravne poteze

- Nace izbral A: telefon ima samo »End focus?« / »Connect 1 to 6 in one stroke.«, steklene krogle, obroč na naslednji številki, črto v accentu, šest črtic napredka in glavni gumb »Keep focusing«; plošča se ob napaki strese. Preklop in različice Now, B, C so odstranjeni. Mac je nespremenjen.
- Postavitev krogov: med zaporednima številkama ni nobenega drugega kroga (vsak je vsaj `radius + minimumGap` od daljice med zaporednima), da se da potegniti naravnost (Nace). Velja za telefon in Mac.
- Testi: Mac 54 ✓ (novo: 200 naključnih plošč za telefon in Mac brez kroga na poti, razdalja do daljice), iPhone UI 4/4 ✓ (sveža namestitev; test izziva zdaj išče »End focus?«). Nameščeno na Nacetov iPhone.

## 2026-12-10 (21) — izziv »Connect 1 to 6«: tri nove različice na preizkus

- Telefon: na vrhu zaslona izziva začasni preklop Now / A / B / C (`challengeLook`); Mac ostane nespremenjen.
- A · Glass: »End focus?«, steklene krogle, naslednja številka obrobljena z accentom, črta v accentu, šest črtic napredka, glavni gumb »Keep focusing«.
- B · Stars: krogle so zvezde (majhna pika, številka nad njo, tarča za prst ostane cela), tanka žareča črta, »Trace the stars from 1 to 6 to end focus.«
- C · Reflect: zgoraj čas v fokusu in število preostalih nalog, plošča na stekleni kartici, glavni gumb »Keep focusing«.
- V A, B, C se plošča ob napaki strese (brez z Reduce Motion).
- Test `testFieldStaysTheSameDistanceAboveTheKeyboard` zdaj preverja razmik šele, ko seznam doseže tipkovnico (na sveži namestitvi je padel).
- Testi: iPhone UI 4/4 ✓ (sveža namestitev), Mac 52/52 ✓; posnetki vseh štirih na simulatorju pregledani; nameščeno na Nacetov iPhone.
- Odločeno (22): A.

## 2026-12-10 (20) — »+« brez ikon, razdelek »Others«, nova pasica

- Meni »+«: samo »New Task« in »New Project«, brez ikon (ikoni sta imeli premalo kontrasta na beli podlagi; Nace 1A).
- Naloge brez projekta imajo siv naslov »Others« (`iconSubtle`, temnejši na Nacetovo željo, kot v Reminders; Nace). Premika se kot projekt (Move Up / Move Down v meniju naslova); projekt tik pod ali nad njim se premakne mimo njega. Mesto je samo na telefonu (`othersPlace`, ni sinhronizirano; predpostavka Claude). To nadomešča odločitev z 2026-12-08 (brez naslova, vedno na vrhu).
- Pasica ob začetku fokusa: »Other apps stay locked while you’re in focus.« (Nace).
- Testi: iPhone UI 4/4 ✓ na simulatorju; nameščeno na Nacetov iPhone. Ni preverjeno: videz »Others« in premikanje na telefonu.

## 2026-12-10 (19) — v2: lasten zaslon zaklepa, razlaga ob prvem fokusu, popravek sinhronizacije fokusa

- Zaslon čez zaklenjeno aplikacijo je Worktidov (razširitvi `WorktideShield`, `WorktideShieldAction`, prenesene iz Still Focused): »You’re in focus« / »Open Worktide to end it.« / »Back to work«; gumb zapre aplikacijo in pošlje obvestilo, tap nanj odpre Worktide. Dovoljenje za obvestila se vpraša ob odobritvi Screen Time ali ob začetku fokusa, ko je kaj izbrano.
- Pred prvim »Start focus« na telefonu opozorilo »Focus locks your apps« z gumbom »Continue« (`hasSeenFocusIntro`).
- Gumb za izbiro aplikacij ima ikono `gearshape` namesto ključavnice (Nace).
- **Popravljena napaka:** iCloud je ob zagonu vrnil staro stanje fokusa (tudi lastno prejšnjo spremembo telefona) in povozil pravkar končan fokus. Zdaj stanje iz iClouda ne velja, dokler lastna sprememba fokusa čaka na pošiljanje.
- Safari se pri izbiri kategorij (»vse aplikacije«) ne zaklene; izbrati ga je treba posebej (lastnost iOS, ni popravljeno).
- Test na napravi `ShieldOnDeviceTests` (samo pravi telefon; Spotify, `LOCKED_APP` ga zamenja): začne fokus, preveri zaslon, »Back to work«, obvestilo, odpre Worktide, konča fokus. Potrebuje Settings › Developer › Enable UI Automation.
- Testi: Mac 52/52 ✓, iPhone UI na simulatorju 4/4 ✓ (+1 preskočen), na Nacetovem iPhonu `ShieldOnDeviceTests` ✓.

## 2026-12-10 (18) — v2: testi

- Trije stari UI testi (`AddTaskKeyboardTests` ×2, `ScrollTests`) popravljeni: pred testom `ensureTestProject` prek »+« › New Project ustvari projekt »UITest«, če ga še ni; testi iščejo samo »Add task to UITest«.
- Z Xcode 26.5 se UI testi niso zagnali na nobenem simulatorju (»test runner hung«, tudi po ponovnem zagonu CoreSimulatorService); z Xcode 27.2 tečejo.
- Testi: Mac 52/52 ✓, iPhone UI 4/4 ✓ (simulator »Worktide UITest«, iOS 26.5). v2 (1.1, build 4) nameščen na Nacetov iPhone.
- Ni preverjeno: ročni preizkus zaklepa na telefonu (glej vnos 16).

## 2026-12-09 (17) — v2: popravki po QA

- Zaklep sledi fokusu iz `DayStore` (`onFocusChange`), tudi ko iCloud spremeni fokus, medtem ko aplikacija živi v ozadju, in ob vrnitvi aplikacije v ospredje; prej samo, dokler je bil pogled na zaslonu. Ugasnjene aplikacije ni mogoče zbuditi.
- V fokusu se ščit ne pobriše, če dostop za hip ni »approved« (ob zagonu); pobriše se samo ob koncu fokusa.
- Izbirnik se ob začetku fokusa zapre; spremembe izbire v fokusu se ne upoštevajo. Noga izbirnika je zdaj »They stay locked until you end focus.« (obljuba o Macu odstranjena, tudi v specifikaciji).
- Pasica samo za fokus, ki se je začel pred manj kot 60 s (`DayStore.focusIsFresh`), ne za fokus, ki je bil prižgan že ob zagonu ali pride s prvim prenosom.
- Gumb s ključavnico: cel krog je tarča (44 × 44, preverjeno v UI testu); če vprašanje za dostop pade z napako, se pokaže isto opozorilo »Screen Time is off«.
- `-endFocus` samo v Debug (`#if DEBUG`).
- Mac izziv: »Keep focusing« prvi za VoiceOver, popup ima lastnost `isModal`.
- Če se izbirnik ob prvem »Start focus« zapre, ker je fokus začel Mac, se `hasAskedForApps` ne nastavi: naslednji »Start focus« vpraša znova.
- Testi: Mac 52/52 ✓ (nova: vsaka sprememba fokusa sporočena, tudi z druge naprave; pravilo svežega fokusa).

## 2026-12-09 (16) — v2: zaklepanje aplikacij, izziv za konec fokusa (veja `v2`)

- Po `docs/v2-design.md`. Zaklepanje vklopljeno: entitlement `com.apple.developer.family-controls` v telefonu; zastavica `SCREEN_TIME` in prazne veje `#else` odstranjene (ena pot kode).
- Telefon: gumb s ključavnico spodaj levo (`lock` / `lock.open`, VoiceOver »Locked apps« · »3 chosen« / »None chosen« / »Screen Time is off«), sistemski izbirnik z besedili iz specifikacije, opozorilo »Screen Time is off« s »Try Again« / »Not Now«. Prvi »Start focus« enkrat vpraša (`hasAskedForApps`), zavrnitev takoj začne fokus. Pasica »Apps you chose stay locked until you end focus.« nad »End focus«, ko se res kaj zaklene.
- Izziv »Connect 1 to 6« prenesen iz Still Focused v `Sources/Shared/Challenge/` (Still Focused nespremenjen): telefon cel zaslon, Mac popup kot New project (Esc, »Keep focusing«, klik na zatemnitev). VoiceOver: krogi so gumbi po vrsti, napovedi »2 of 6«, »Wrong number. Start again from 1.«, »Focus ended.«; Reduce Motion brez animacij. Če fokus konča druga naprava, se izziv zapre sam.
- Testi: Mac 50/50 ✓ (nova testa za postavitev na Macovi plošči in ponovni začetek po napaki). UI test `FocusChallengeTests` ✓ (Start focus → zavrne Screen Time → End focus → izziv → »Keep focusing« → fokus ostane). Za čiščenje po testu zagonski argument `-endFocus` (samo za UI teste: poteze skozi šest točk test ne zna narisati).
- Trije starejši UI testi (`AddTaskKeyboardTests` ×2, `ScrollTests`) padejo tudi brez sprememb (preverjeno na zadnjem commitu): iščejo gumb »Add task to…«, ki ga od postavitve H2 (2026-12-08) ni več. Niso popravljeni.
- Simulator iPhone 17 Pro s prijavo v iCloud ima iz razvojnega vsebnika star fokus (185 h), ki se vrača; UI testi zdaj tečejo na novem simulatorju »Worktide UITest« brez iCloud.
- Nameščeno na Nacetov iPhone (razvojni podpis z Family Controls). Ni preverjeno: ali drugi `requestAuthorization` po zavrnitvi znova pokaže okno (od tega je odvisen »Try Again«), zaklep na napravi, pasica, Mac popup na pogled.

## 2026-12-08 (15) — README

- README: tri slike iz `docs/app-store/iphone-6.9/` (seznam, fokus, orb) pod glavno sliko; opomba, da je Berna design system zaseben paket in se projekt brez dostopa do njega ne zgradi.

## 2026-12-08 (14) — GitHub repo, posnetki za App Store

- Git in prvi commit, push na github.com/nacebertoncelj-oss/worktide (zaenkrat privaten; Nace ga bo naredil javnega). `.gitignore` (build, generiran `Worktide.xcodeproj`, `.claude/`, skrivnosti), README, CLAUDE.md (kaj je, kako zagnati), CI (GitHub Actions: xcodegen, Mac testi, gradnja za iPhone; design system iz `Berna-design-system-`, za privatnega potreben secret `BERNA_DS_TOKEN`), Dependabot za Actions. gitleaks: brez najdb.
- Berna design system: commit `calm`/`stagger` in smernice »Mode change: a sequence« pushan.
- App Store: 5 slik za iPhone 6,9" v `docs/app-store/iphone-6.9/` (namizje z AI fotografijo in pravim zaslonom, panorama seznam/fokus, stopnje orba, potegi); demo podatki in posnetki iz kopije projekta (`-nosync`, `-demoHour`, `-demoFocusMinutes`). Mac: okno načrtovanja 2880×1800 zajeto (demo različica z ločeno datoteko `demo.json` in nastavitvami, brez iCloud); fokus še ni zajet.
- Napaka: demo različica za Mac je bila prvič zgrajena s staro nastavitvijo ikone (siva ploščica v ⌘Tab); popravljeno, ikona preverjena z `NSWorkspace`.

## 2026-12-08 (13) — Ikona za Mac v formatu Icon Composer; build 2 in 3; test sinhronizacije

- Build 2 (push + fetch) za iPhone in Mac v TestFlightu in nameščen. Test: telefon → Mac brez ponovnega zagona ✓ (~35 s); Mac → telefon ✓ (3 s po odprtju aplikacije na telefonu; ugasnjena aplikacija na iOS ne dobi pusha v ozadju).
- **Ikona za Mac:** tudi polna kvadratna slika v appiconset je bila v macOS 26 v sivi ploščici. Zdaj `Resources/WorktideMac.icon` (Icon Composer: ena plast `Worktide.png` = `AppIcon-1024.png`, brez stekla, sence, prosojnosti), samo v Mac tarči (`type: file`, `ASSETCATALOG_COMPILER_APPICON_NAME: WorktideMac`; telefon ga izključuje). Xcode iz nje naredi `Assets.car` (IconImageStack) in `WorktideMac.icns` za starejši macOS. Stare Mac PNG v appiconset vrnjene (neuporabljene).
- Preverjeno trikrat z `NSWorkspace.icon(forFile:)` (kot jo izriše macOS): Release build, majhne velikosti 32/64 in `.icns`, arhiv build 3 – vse zaobljen kvadrat brez ploščice. `ictool` izris ✓.
- Build 3 za Mac naložen (prvi poskus izvoza je padel, drugi uspel). `CURRENT_PROJECT_VERSION` = 3.
- V načrtu sta ostali testni nalogi »QA sync test« in »Mac test«.

## 2026-12-08 (12) — TestFlight na napravah; test sinhronizacije v Production; ikona za Mac; push

- TestFlight 1.0 (1) nameščen na iPhone in Mac (račun App Stora na obeh mora biti tisti, s katerim je bilo povabilo sprejeto).
- **Ikona za Mac:** stara (zaobljen kvadrat z robom in senco) je v macOS 26+ v sivi ploščici. Mac velikosti so zdaj iz polne slike `AppIcon-1024.png` (sistem sam zaobli); stare v `~/Documents/worktide-old-mac-icons/`. Na macOS 15 bo ikona kvadratna; za oboje bo kasneje potreben Icon Composer (`.icon`).
- `CURRENT_PROJECT_VERSION` = 2. Arhiv za Mac (build 2) je narejen, upload ni uspel: Xcodu je potekla prijava (oba računa).
- **Test v Production** (UI test `PhoneDrive` v kopiji poganja aplikacijo iz TestFlighta po bundle ID, brez zamenjave; podatki Maca prebrani iz vsebnika): Mac → telefon v 25 s ✓; telefon → Mac (naloga in fokus) pride šele ob ponovnem zagonu Maca ✗. Vzrok: aplikacija se ne prijavi za push.
- Popravek: `registerForRemoteNotifications` na obeh (app delegate), `CloudSync.fetchNow()` ob aktivaciji aplikacije in vsako minuto kot rezerva. 42 testov ✓, gradnji ✓. Ni še preverjeno na napravah (potreben build 2 v TestFlightu).
- Testna naloga in fokus pobrisana; stanje na obeh napravah enako kot pred testom.

## 2026-12-08 (11) — CloudKit v Production; prvi build v App Store Connect

- CloudKit shema prenesena v Production (Task, Project, State; `Profile` pred tem izbrisan iz Development; `Users` je sistemski).
- App Store Connect: zapis Worktide (iOS + macOS) ustvaril Nace.
- Arhiv Release in upload 1.0 (1) za iPhone in Mac uspešna (`build/release/`, `ExportOptions.plist`: app-store-connect, upload, avtomatsko podpisovanje). Opozorilo Apple: od aprila 2027 je potreben iOS 27 SDK.
- Odprto: status trgovca (DSA) v Business, stran za podporo v apps-legal ni objavljena, posnetki zaslona, cena.

## 2026-12-08 (10) — Priprava na objavo

- Nace je preizkusil Mac (deluje).
- `../apps-legal/worktide/support/` (index.html + support.md): stran za podporo; ni commitana ne objavljena (to stori Nace).
- `docs/APP-STORE.md`: ime, podnaslov, promocijsko besedilo, opis, ključne besede, URL-ji, zasebnost (Data Not Collected), opombe za pregled, posnetki. Odprto: cena, telefon za pregled.
- CloudKit: tipi `Task`, `Project`, `State` v coni `Worktide`; Nace jih prenese v Production po navodilih v klepetu. Opozorilo: trenutni načrt je v Development, App Store/TestFlight uporablja Production (začne prazen).

## 2026-12-08 (9) — QA popravki in privacy manifest

- **Odločeno (Nace):** popravi vse iz prvega sklopa QA; primeri na telefonu: vrstica »These are examples · Clear«, prva lastna naloga/projekt počisti primere; kontrast »Add task« ostane.
- Podatki: neberljiv `worktide.json` se premakne v `worktide.unreadable-<čas>.json` (ne prepiše se); `addTask`/`addProject` ob primerih najprej počistita primere (konec izgube ob prvem fetchu `keepOnly`).
- Telefon: »Undo« razveljavi točno svojo spremembo (`UndoOffer.revert`: odkljukaj nazaj, `restoreTask`, `putBack`), odkljukanje umakne svoj »Undo«; `swipedID` počiščen po Delete/Tomorrow; fokus z Maca: tipkovnica se zapre, natipkano se shrani (polje ostane do takrat); urejana vrstica nad tipkovnico (`.id(Slot.task)`); pri dostopnih velikostih pisave je ura pod imenom; Move Up/Down preskoči skrite projekte (`DayStore.projectStep`); vrstice v »leaving« se ne dvignejo, vlečenje se konča, če naloga izgine; prelomi vrstic iz lepljenja → presledki; VoiceOver: status z uro in Now/Next/Late, »Add task to <projekt>«, napoved »Undo«, Undo 3× dlje z VoiceOverjem, UndoBar brez fiksne višine; Reduce Motion povsod (`phoneMotion`). Telefon ne uporablja več `UndoManager`.
- Mac: fokus (tudi s telefona) zaključi polja (`makeFirstResponder(nil)`; vrstica za novo nalogo doda in se zapre), zapre popup in meni, počisti undo; spuščanje bere nalogo iz samega spusta (`[NSItemProvider].loadTaskID`), tuje besedilo ali star `draggedTaskID` ne premakneta ničesar; odkljukana naloga ni več izbrana, ↑/↓ preskoči opravljene; Move Up/Down preskoči skrite projekte; `moveUnfinishedToToday` počisti undo (nič več undo čez polnoč).
- `Resources/PrivacyInfo.xcprivacy` (brez sledenja, brez zbranih podatkov, UserDefaults CA92.1) v obeh aplikacijah (preverjeno v zgrajenih .app).
- Preverjeno: 42 testov (5 novih), 12/12 UI testov telefona v simulatorju (nova: untick+Undo, Undo po preimenovanju druge naloge, dotik po brisanju, primeri, urejanje nad tipkovnico); nameščeno na iPhone; Mac ponovno zagnan.
- Ni preverjeno: Mac na pogled in fokus z druge naprave v živo; konflikt CloudKit (ostane za 1.0.1), drsenje med vlečenjem, VoiceOver premik naloge, prazno stanje brez nalog (samo orb).

## 2026-12-08 (8) — Nižji orb pas na Macu; v1 brez zaklepanja; QA pregled pred objavo

- Mac: `WorktideMetrics.orbBandHeight = orb × 0,75` (pas ~¼ nižji, orb enako velik). Ni vizualno preverjeno (zajem zaslona na Macu ni dovoljen; Mac UI testi brez dovoljenj za dostopnost/snemanje ne vidijo okna).
- **Odločeno (Nace):** prva različica brez zaklepanja aplikacij (ONBOARDING posodobljen).
- QA: dva neodvisna pregleda kode (telefon, Mac+Shared) in UI testi telefona v simulatorju v kopiji z načinom `-qa` (primeri v pomnilniku, brez iCloud). 8/10 testov zelenih, 2 padla zaradi testa (dvoumen »Done«; »End focus« je 4 s skrit pod »Undo«). Accessibility audit: kontrast »Add task« (izbrani `iconSubtle`) in dveh vrstic.
- Najdbe (čakajo Nacetovo potrditev, nič še ni popravljeno):
  - podatki: telefon nima »Clear examples«, `hasExamples` ostane true → prvi uspešen fetch (`keepOnly`) izbriše vse, kar je uporabnik ustvaril na telefonu; neuspešno branje `worktide.json` prepiše datoteko s primeri; konflikt v CloudKit pošlje lokalne vrednosti čez strežniške;
  - telefon: »Undo« razveljavi zadnjo spremembo katere koli vrste (in odkljukanje + Undo spet odkljuka); po Delete/Tomorrow prvi naslednji dotik ne naredi nič (`swipedID`); ko Mac začne fokus, se natipkano izgubi; pri urejanju imena vrstica ostane pod tipkovnico; pri veliki pisavi se ime lomi sredi besede (ura `fixedSize`); med vlečenjem seznam ne drsi; Move Up/Down zamenja s skritim projektom; prelomi vrstic v imenu ob lepljenju; besedilo primera »phone only shows and ticks« je zastarelo;
  - Mac: fokus, začet na telefonu, pusti odprta polja/popup/meni urejljive; `draggedTaskID` ostane po preklicanem vlečenju (besedilo iz druge aplikacije potem premakne staro nalogo); izbira lahko pade na skrite naloge (⌘⌫ izbriše nevidno, ⌘N na skrit projekt); ⌘Z v fokusu še ureja; undo seže čez polnoč;
  - dostopnost: VoiceOver ne prebere ure/Now/Next, »Add task« brez imena projekta, ni akcije za premik, Undo 4 s; Reduce Motion ni povsod.
- Objava še potrebuje: PrivacyInfo.xcprivacy (oba), objavljena politika zasebnosti in stran za podporo (apps-legal), CloudKit shema v Production.

## 2026-12-08 (7) — Mac dobi telefonske odločitve

- **Odločeno (Nace):** na Mac prenesemo točke 1–6; urnik v fokusu ostane (umirjen).
- Fokus na Macu po zaporedju (`FocusSequence` v `Shared/FocusFade.swift`, zdaj tudi za telefon): najprej izginejo »New project«, »Add task«, obvestilo o primerih, namig o vlečenju in prazni projekti; nato kartice (naloge, potem urnik kot indeks 1) postanejo obrobe (`WorktideCard(isOutline:)`, pretapljanje). Besedilo sivo (`Text.focusFade`, prestavljen v Shared). V fokusu ni menijev (`worktideMenu` brez vnosov se ne odpre), preimenovanja, spuščanja, ročajev urnika ne ukazov za urejanje (⌘N, ⇧⌘N, Rename, ⌘E, ⌥⌘→, ⌘⌫); kljukanje in izbira ostaneta. Celo okno ima `.animation(calm, value: isFocusing)`.
- Orb na Macu v fokusu izriše čas (B3).
- Naloge brez projekta: kartica brez naslova na vrhu, tudi ko projekti obstajajo (ko ima naloge ali se dodaja); ⌘N brez izbrane naloge doda tja (obstoječe vedenje). Vedno ima »Add task«.
- Nov projekt na vrh (`addProject(_:atTop: true)`); »Add task« v `iconSubtle`; projekti z vsemi opravljenimi nalogami se skrijejo; »All done for today«.
- Preverjeno: 37 testov, gradnja za iPhone in Mac; Mac aplikacija ponovno zagnana.
- Ni preverjeno: videz in prehod na Macu (zajem zaslona ni dovoljen); fokusa nisem preklopil, ker bi se sinhroniziral na telefon.

## 2026-12-08 (6) — Zaporedje izbrano in v Berna design sistemu; Tweaks spet odstranjen

- **Odločeno (Nace):** prehod v fokus je »zaporedje«; postane del Berna smernic.
- Berna paket: `BernaMotion.calm` (0,6 s smooth) in `BernaMotion.stagger` (0,075 s); `motion.json`, README in razdelek »Mode change: a sequence« v `transitions.md` (vrstni red, zrcalni izhod, pretapljanje dveh videzov, brez animiranja barve/velikosti besedila). Paket ni commitan; nameščena kopija skilla se osveži z `scripts/install-skill.sh`.
- Worktide: `FocusTransition`/`FocusMotion` odstranjena, uporablja `calm` in `stagger`; `TweaksConsole.swift` spet odstranjen (xcodegen).
- Preverjeno: gradnja za iPhone, 37 testov na Macu, nameščeno na iPhone.

## 2026-12-08 (5) — Fokus: obrobe izbrane; »Add task« najtemnejši; dva prehoda v fokus (Tweaks)

- **Odločeno (Nace):** v fokusu kartice kot obrobe (B); »Add task« in njegov »+« v `iconSubtle`. `FocusLook`, `AddTone` in poskusna barva odstranjeni.
- `GlassListSurface` ima le `glass` in `outline`; oba sta narisana drug čez drugega in se pretopita (prej `switch` = skok); črte med vrsticami se pretopijo.
- Tweaks »Prehod v fokus« (`FocusTransition`, `@AppStorage("focusTransition")`, privzeto 1):
  - 1 · hkrati: vse v enem mehkem gibu, dolgem kot rast orba (`smooth`, 3 × `standardDuration`);
  - 2 · zaporedje: najprej gre urejanje, nato kartice ena za drugo od zgoraj (zamik `standardDuration / 4`).
  - Pri obeh: »Add task«, »+« in prazni projekti gredo hitro ven pred premikom kartic in se ob izhodu vrnejo šele, ko so kartice naredile prostor. Celoten zaslon ima `.animation(value: isFocusing)`, zato velja tudi, ko fokus začne Mac.
- **Popravljeno med preverjanjem:** besedilo nalog je med prehodom izginilo (sprememba barve besedila z animacijo) → `Text.focusFade` pretopi dve barvi. Naslov projekta je ob spremembi velikosti potoval ločeno od kartice → naslov ostane `headline`, v fokusu le sivejši.
- Preverjeno: UI test s posnetki med prehodom (0,1–1,3 s, oba prehoda, v fokus in iz njega); nameščeno na iPhone.
- Ni preverjeno: gladkost pri 120 Hz na telefonu (posnetki so posamezne sličice).

## 2026-12-08 (4) — Vsi meniji na telefonu sistemski; kartice v fokusu (Tweaks); svetlost »Add task«

- **Odločeno (Nace):** na telefonu so vsi meniji sistemski (doslednost). Meni naslova projekta ima sive ikone (`.tint(textSecondary)`).
- `WorktideMenu.swift` je zdaj samo za Mac (`#if os(macOS)`); s telefona odstranjen host, `systemImage` in iOS mere.
- Kartice ostanejo tudi v fokusu. Tweaks »Kartice v fokusu« (`FocusLook`, `@AppStorage("focusLook")`, privzeto A):
  - A · tihe: `GlassListSurface.faint` (samo `glassTint`, brez roba in sence), brez naslovov projektov, brez črt;
  - A2 · tihe z imeni: kot A, z naslovi projektov (dodano na Nacetovo željo);
  - B · obrobe: samo obris (`border`), tihi naslovi, brez črt;
  - C · ena spredaj: kartica s trenutno/naslednjo nalogo je odprta, druge so zložene v vrstico z imenom in številom nalog; dotik jo prinese naprej.
  V fokusu se pokažejo samo skupine z nalogami. Ploski seznam (`card`) odstranjen.
- Tweaks »Svetlost »Add task«« (`AddTone`): Zdaj (`textTertiary`), Temnejši (mešanica `textTertiary`/`iconSubtle`, poskusna barva brez tokena), Najtemnejši (`iconSubtle`). Velja za besedilo in »+« v vrstici, ne za plavajoči »+«.
- Konzola Tweaks je spet zgoraj desno (odpre se navzdol), vidna tudi v fokusu.
- Preverjeno: 37 testov; UI test s posnetki (fokus A/B/C, odtenki, sivi meni); nameščeno na iPhone.

## 2026-12-08 (3) — Tweaks odstranjen; nova naloga brez naslova; vlečenje kot v Reminders

- **Odločeno (Nace):** H2 (kartice), spodnja vrstica »Zdaj«, dodajanje B + ⊕; konzola Tweaks odstranjena. Nov projekt gre na vrh. Nova naloga brez projekta je na vrhu brez naslova (ne pod »Others«). Dolg pritisk na nalogo naj jo vidno dvigne kot v Reminders.
- Odstranjeno: `ListLook`, `AddStyle`, `BottomBar`, `TweaksConsole.swift` (xcodegen), `NewTaskButton`, `FocusBar(isCompact:)`, `hidesDividerBelow`, iOS `PressMenuTrigger`, gumb »New project« pod seznamom, črta za mesto pristanka.
- `DayStore.addProject(_:atTop:)` (telefon `true`, Mac nespremenjen).
- Vlečenje: naloga lebdi pod prstom (`TodayDragPreview`, `bernaFloating`, širina vrstice); prazen prostor se odpre tam, kjer bi pristala (`dragGap`), njena vrstica se zapre. Vrstica ostane v svojem `ForEach`, da UIKit kretnja ne izgine.
- Dotik: kljukica (s 44-pt tarčo) odkljuka, ime ureja.
- **Popravljena napaka:** skrita gumba »Delete« in »Tomorrow« sta lovila dotike ob robu vrstice (dotik levo je prestavil nalogo na jutri). Zdaj sta narisana samo, ko sta odkrita.
- Dolg pritisk na naslov projekta: SwiftUI `LongPressGesture` ni delal na telefonu, UIKit `HoldPan` na naslovu se ni sprožil. **Na preizkus (Nace):** sistemski `.contextMenu` (Rename, Move Up/Down, Delete Project); v simulatorju deluje. Če ostane, je `WorktideMenu` na telefonu neuporabljen (host, iOS mere, `systemImage`) in ga pospravim.
- Preverjeno: 37 testov; UI test v simulatorju (posnetek med vlečenjem, spust, nov projekt na vrhu, nova naloga brez naslova, dotik ob robu odkljuka); nameščeno na iPhone.

## 2026-12-08 (2) — Dodajanje B + ⊕; nove kretnje; meni po iOS merah

- **Odločeno (Nace):** vrstica »Add task« na koncu vsakega projekta in »+« spodaj desno z »New Task« / »New Project«; kretnje po seznamu A–D v klepetu; dolg pritisk naloge samo za vlečenje (moj predlog, Nace je vprašal, potrdil sem ga in naredil).
- `AddStyle.rowsAndPlus` (»B + ⊕«) je privzet; ključ je zdaj `addStyle.v2`, da se privzeta izbira pokaže tudi na telefonu. Ostale možnosti so še v Tweaks.
- Naloga: dotik levo od besedila (`textInset`) odkljuka, na besedilu ureja; `SwipeToDelete` → `SwipeActions` (levo Delete, desno Tomorrow, `moveTaskToNextDay` + Undo); `HoldPan` takoj dvigne nalogo (meni naloge in `dragStart` odstranjena). Dostopnost: dodano »Move to Tomorrow«.
- Naslov projekta: Rename, Move Up/Down (onemogočeno na robu), črta, Delete Project.
- `WorktideMenu`: `MenuEntry.button` ima `systemImage` (ikona samo na telefonu); na telefonu `body` in `md` odmik, na Macu nespremenjeno `footnote`.
- Preverjeno: 37 testov (Mac); UI test v simulatorju s posnetki (meni »+«, poteg desno, meni projekta, dotik imena odpre urejanje); nameščeno na iPhone.
- Ni preverjeno: poteg levo in vlečenje po novem (brez menija) na telefonu; meni na Macu na pogled.

## 2026-12-08 — Spodnja vrstica v Tweaks (1, 2, 2 z namigom)

- Nace: ob sredinskem »Start focus« ni prostora za »+ New Task«; želi v Tweaks preizkusiti predloga 1 in 2 ter 2 z minimalnim namigom.
- Nova izbira `BottomBar` (`@AppStorage("bottomBar")`, privzeto `current`):
  - 1 · vrstica: dodajanje levo (D »+ New Task« ali A »+«), manjši »Start focus« (`size: .small`) desno;
  - 2 · orb: dotik orba začne fokus, gumba »Start focus« ni; konča se še vedno z »End focus« (zablodel dotik ga ne konča);
  - 2 · orb + namig: v orbu tiho »Tap to focus« (`footnote`, `textSecondary`), samo izven fokusa.
- `FocusBar(isCompact:)` v obeh različicah (tudi `SCREEN_TIME`).
- Konzola Tweaks je zdaj zgoraj desno in se odpre navzdol (`TweaksConsole(opensDown:)`), da ne prekriva spodnje vrstice.
- Preverjeno: UI test v simulatorju (vse štiri možnosti, z A in D; dotik orba začne fokus); gradnja za iPhone uspešna.
- Nameščeno na iPhone in zagnano.

## 2026-12-07 (7) — Hierarhija seznama H1/H2; datum iz Tweaks odstranjen

- Nace: na zaslonu za dodajanje je vse podobne barve; želi dve različici hierarhije med nalogo, projektom in prazno kljukico. Postavitve datuma naj gredo iz Tweaks, ker je B3 izbran.
- Odstranjeno:
  - `HeadingPlace` in `DayStatus`;
  - postavitve A, B1, B2, C;
  - `hidesCore`, `OrbView.tint` in `coreHide` v shaderju.

  Orb v fokusu vedno izriše čas (B3) in ga pove tudi VoiceOverju.
- Nova izbira `ListLook` (`@AppStorage("listLook")`, privzeto `current`):
  - H1: ena kartica; naslovi projektov `headline` beli, nad njimi `md` prostora, pod njimi ni črte (`ContainerValues.hidesDividerBelow` v `GlassList`);
  - H2: vsak projekt na svoji kartici, beli naslov nad njo.
- Pri obeh je prazna kljukica (D · Reminders) črtkana, bleda in nižja (44 pt).
- Preverjeno: UI test in posnetki H1/H2 (z D); 37 testov; nameščeno na iPhone.
- Odprto: spodaj ni prostora za »+ New Task« ob »Start focus« (pogovor teče).

## 2026-12-07 (6) — Čas v orbu B3 izbran; dodajanje kot v Reminders

- **Odločeno (Nace):**
  - čas fokusa je B3 (orb ga izriše iz delcev), datuma ni; `headingPlace` ima zdaj privzeto `inOrbParticles`;
  - pri dodajanju mu je všeč »A · en gumb«, želi pa preizkusiti še kopijo Apple Reminders.
- Nova možnost `AddStyle.reminders` (»D · Reminders«):
  - »+ New Task« spodaj levo doda nalogo brez projekta, ki je pod naslovom »Others«, ko projekti obstajajo;
  - vsak projekt se konča s prazno kljukico, ob dotiku se tam odpre polje;
  - vrstica, v katero se piše, je poudarjena (`BernaColor.fill`, zaobljena);
  - Return doda nalogo in odpre naslednjo.
- Konzola Tweaks je spodaj desno, razen pri A (spodaj levo).
- Viri o Reminders:
  - Apple support 102484 (»+ New Reminder«);
  - Apple Community (opomniki brez razdelka gredo v »Others«);
  - Apple vodič za Mac (dodajanje na dnu razdelka).

  Poudarjene vrstice v virih ni, narejena je po Nacetovem opisu.
- Preverjeno: UI test (izbira D, New Task → polje pod Others, Return → naslednje, prazna kljukica v Gemini Bilje); 37 testov; nameščeno na iPhone.
- Odprto: »+ New Task« in »Start focus« sta spodaj blizu skupaj (približno 12 pt).

## 2026-12-07 (5) — Tweaks: čas fokusa v orbu, tri različice

- Nace: postavitev »v orbu« mu je všeč (en element manj), a bele številke čez orb ne; čas naj bo zlit z orbom. Želi vse tri predloge v Tweaks.
- `HeadingPlace.inOrb` je zamenjan s tremi različicami:
  - B1 »za delci«: tanke številke v barvi faze pod orbom, delci letijo čez;
  - B2 »sij«: številke nad orbom v barvi faze, s sijem in `plusLighter`;
  - B3 »iz delcev«: petina delcev orba izriše čas.
- Orb (skupen za Mac in telefon):
  - `OrbView` ima `digits` in `hidesCore` ter `OrbView.tint(doneCount:)`;
  - `OrbRenderer.setDigits` naredi točke iz besedila (CoreText v sivinsko sliko);
  - shader ima `coreHide`, `digitMix`, `digitCount` in buffer 2 s točkami števk.
- Na Macu se nič ne spremeni (privzete vrednosti).
- Preverjeno: vse tri različice v fokusu (UI test, preklop v konzoli); 37 testov; build Mac in telefon; nameščeno na iPhone.

## 2026-12-07 (4) — Tweaks: kako se dodaja naloga

- Nace: vrstica »Add task« skupaj z »+« ob projektih deluje zmedeno in neprofesionalno. Želi tri predloge v Tweaks, da se o naslovu in dodajanju odloči hkrati.
- Izbira `AddStyle` (`@AppStorage("addStyle")`, privzeto `current`):
  - Zdaj: kot doslej;
  - A: en plavajoč »+« spodaj desno, ki najprej vpraša za projekt (kot Things, Todoist);
  - B: brez »+« v naslovih, vsak razdelek se konča s tiho sivo vrstico »Add task« (kot Reminders);
  - C: brez vrstice, tudi naloge brez projekta imajo naslov »Tasks« z »+«.
- Konzola Tweaks je zdaj spodaj levo, da je desno prostor za »+« iz A.
- Postavitev naslova A je zdaj del seznama in se pomika z njim; prej je bila pritrjena in seznam je šel pod njo.
- Preverjeno: posnetki vseh treh različic, potek A z UI testom (meni projektov → polje v Gemini Bilje → naloga dodana), 37 testov, nameščeno na iPhone.

## 2026-12-07 (3) — Tweaks: kje sta datum in čas fokusa

- Nace: postavitev naslova (datum / »Focus · 0:42«) mu ni všeč; želi tri predloge s stikalom v aplikaciji.
- Dodana konzola Tweaks (`Sources/iPhone/TweaksConsole.swift`, iz skilla `tweaks`), gumb spodaj desno, skrit med tipkanjem.
- Izbira `HeadingPlace` (`@AppStorage("headingPlace")`, privzeto `current`):
  - Zdaj: levo nad seznamom;
  - A: sredinska vrstica pod orbom;
  - B: brez datuma, v fokusu čas v sredini orba;
  - C: nad gumbom fokusa spodaj.
- Preverjeno: vse štiri izven fokusa in v fokusu (posnetki v simulatorju); konzola se odpre in preklopi (UI test); 37 testov; nameščeno na iPhone.
- Ko Nace izbere: zmagovalec postane privzet; konzolo pred TestFlightom odstranimo ali skrijemo z `#if DEBUG`.

## 2026-12-07 (2) — Fokus: samo kljukanje

- **Odločeno (Nace):**
  - Zaklepanje aplikacij pride že v prvo različico. Pred tem je treba pri Applu zaprositi za Family Controls (Distribution).
  - Fokus ohrani minimalističen videz in hkrati zaklene urejanje. Dodajanje je v fokusu umaknjeno.
- `TodayView.swift`, v fokusu:
  - ni »Add task«, ni »+« ob projektih, ni menija ob držanju ne potega za brisanje;
  - ob začetku se zapre odprto polje;
  - naslov je »Focus · 0:42« (h:mm, osveži se vsako minuto) namesto datuma;
  - vrstice so enako visoke kot izven fokusa, ure enake velikosti.
- Obkljukana naloga med izginjanjem ostane na svojem mestu (prej je najprej skočila na dno projekta).
- Preverjeno: 37 testov; UI test v kopiji projekta (fokus, držanje in poteg v fokusu ne naredita nič, kljukica in Undo v fokusu); nameščeno na iPhone.
- Naslednje:
  - pasica ob začetku fokusa (»Apps you chose stay locked until you end focus.«);
  - zaklepanje aplikacij (`SCREEN_TIME`);
  - konec fokusa z vzorcem s pikami (iz Still Focused).

## 2026-12-07 — UX pregled telefona, točke 1–4

- App Store pregled (2026-12-02) je v `../App-Store-audit-2026-12-02.md`. UX pregled telefona v simulatorju (iPhone 17, brez iCloud računa): 10 točk; Nace je potrdil izvedbo točk 1–4.
- `TodayView.swift`:
  1. Kljukica ostane prečrtana `BernaMotion.interstitialHold` sekund, nato zapusti seznam. »Undo« se pokaže 4 s namesto gumba fokusa, tudi po brisanju.
  2. Projekt z vsemi opravljenimi nalogami se skrije; pod datumom se pokaže »All done for today«.
  3. Naloge brez projekta so vedno prve, brez naslova, z vedno vidno vrstico »Add task«. To popravi napako iz 2026-12-01.
  4. Naslov je datum; oznake »Now« / »Next« in zamujena ura; orb je tretjino manjši.
- Preverjeno:
  - build telefona in Maca;
  - 37 testov;
  - v simulatorju z UI testom v kopiji projekta: prvi zagon, kljukanje, razveljavitev kljukice in brisanja, »Add task« brez projekta, vse opravljeno, samo projekti, Now/Next/zamujeno, fokus.
- Ni preverjeno:
  - UI testi v projektu (`AddTaskKeyboardTests`);
  - na telefonu: namestitev ni uspela, ker je bil telefon zaklenjen.
- Opomba: ko je v projektu vse opravljeno, se ga na telefonu ne da več dopolniti (skrit je); dodaj na Macu ali z »Add task« brez projekta.
- Naslednje (točke 5–10 pregleda): kretnje v primerih in »Clear examples«, »New project« pod gumbom fokusa, pomen fokusa brez zaklepanja, meni naloge (Move to Tomorrow / Project), velika pisava, prazno stanje.

## 2026-12-01 — Brez profilov, telefon samo Sections

- **Odločeno (Nace):** profila Work/Personal odstranjena (aplikacija je za delo); na telefonu ostane postavitev Sections.
- UI: segmentni izbirnik na Macu in čipa na telefonu odstranjena, `ProfileSwitcher.swift` izbrisan; `ProjectLayout`, Cards, Tabs in izbirnik postavitev odstranjeni. Mac: `.id(store.day)`, drsenje ob menjavi dneva ostane.
- Model: `Profile` in `profileID` odstranjena iz `DayPlan`, `DayStore`, `CloudSync`. Selitev ni potrebna: dekoder prezre stari ključ, Nacetova projekta »Rolling loud« in »GTA 6« s 4 nalogami sta zdaj na skupnem seznamu. Nov test `oldWorkAndPersonalDataLoadsIntoOneList`.
- UI testi prirejeni na Sections (gumbi »+« z oznako »Add task to …«; pričakovan razmik 58 pt namesto 74).
- Preverjeno: 37 testov, 3 UI testi (simulator), build obeh, nameščeno na iPhone, Mac znova zagnan.
- Odprto (QA): brez nalog brez projekta in ob obstoječih projektih ni mogoče dodati naloge brez projekta (`TodayView.groups`); »+« je v fokusu najsvetlejši element. Pregled pred App Store (privacy manifest, CloudKit produkcija, prazna stanja, razveljavitev …) čaka na Nacetove odločitve.

## 2026-11-17 (3) — Profili (Work, Personal)

- **Odločeno (Nace):** profil loči vse (projekte, naloge, urnik, orb); izbrani profil je na vsaki napravi svoj; izbirnik v treh različicah na izbiro.
- Model: `Profile` (`DayPlan.swift`), `profileID` na `Project` in `PlanTask` (`nil` = prvi profil `Profile.firstID`, »Work«, enak na vseh napravah, zato stari podatki brez selitve pripadajo njemu). `Content.profiles` je prazen, dokler profila nihče ne doda ali preimenuje. Izbrani profil v `UserDefaults` (`profileID`).
- `DayStore`: `projects` in `dayTasks` kažeta samo izbrani profil; `selectProfile`, `addProfile` (ga tudi pokaže), `renameProfile`, `deleteProfile`; `moveProject` menja po id. iCloud: nov tip zapisa `Profile` (name, order), polje `profileID` na Task in Project. **Shemo v CloudKit Console je treba pred produkcijo znova deployati.**
- Tri različice izbirnika (`ProfileSwitcher.swift`, `@AppStorage("profileSwitcher")`, začasni izbirnik »A Chips / B Title / C Avatar« na vrhu okna na Macu in pod izbirnikom postavitev na telefonu): A čipi profilov in »+« (desni klik / držanje na čipih → Rename, Delete), B ime profila kot naslov s puščico in menijem (na Macu v pasu z orbom, na telefonu namesto »Tasks«), C krog z začetnico in menijem (na Macu pred »Start focus«, na telefonu desno od »Tasks«). Meni: profili s kljukico, New Profile…, Rename…, Delete…. `MenuEntry.button` ima zdaj `checked`; nov `worktideMenuOnTap`.
- V fokusu na telefonu sta A in C skrita, B ostane (je naslov).
- Nace: »Can it be in the top bar?« Na Macu je izbirnik zdaj meni v naslovni vrstici (ime profila, ob »Today«): profili s kljukico, New / Rename / Delete. Različice A/B/C in njihov izbirnik na Macu odstranjeni; na telefonu ostanejo za izbiro.
- 2026-11-18, Nace: »Make work & personal a switcher«: v naslovni vrstici je zdaj segmentni izbirnik profilov (en klik za preklop) in ob njem gumb »…« z New / Rename / Delete.
- Nace: »add animation«: ob preklopu profila ali dneva stolpca zdrsneta 48 pt s strani (desni profil / naslednji dan z desne) in zbledita; drugje ostane samo zbledenje. Reduce Motion: brez gibanja.
- 2026-11-18, Nace: »remove profile options. Work and personal are the only 2 modes«: profila sta stalna (`Profile.work`, `Profile.personal`; Personal ima id, ki ga je dobil na Macu, da njegov projekt in 2 nalogi ostaneta). Dodajanje, preimenovanje, brisanje, zapis `Profile` v iCloud, meni »…« in različice A/B/C odstranjeni. Telefon: čipa Work / Personal nad »Tasks« (v fokusu skrita). Preverjeno: 37 testov, build obeh. Telefon ni dosegljiv, ni nameščeno.
- 2026-11-18, Nace: črta med Tasks in Schedule je 3 pt (prej 1 pt; 3 ni na lestvici, Nace izrecno).
- Preverjeno: 39 testov (3 novi), build obeh, Mac aplikacija znova zagnana. Ni preverjeno: videz v živo (posnetek zaslona ni uspel), sinhronizacija profilov; telefon ni bil dosegljiv, ni nameščeno.

## 2026-11-17 (2) — Mac: gumb za možnosti projekta namesto števca

- Nace: namesto »0 of 4 done« v glavi kartice projekta stoji gumb za možnosti (»…«), vedno viden, ne le pod kazalcem. Števec odstranjen. `TasksColumn.swift`.
- Okvir naloge na razporedu (Nace: več roba ob straneh in zgoraj, da ročaj ne prekrije besedila): vodoravno 12 pt (prej 8), zgoraj 8 pt (prej 2); polurni okvir (28 pt) še vedno sprejme vrstico s kljukico. `ScheduleColumn.swift`.
- Ura v razporedu je 96 pt visoka (prej 56), da polurni okvir (92 pt / 2 − 4 = 44 pt) sprejme naslov in podrobnosti v dveh vrsticah (Nace: polurna naloga je pokvarila videz). `WorktideMetrics.hour`. Razpored je zato daljši in drsi v svojem okvirju.
- Ročaj med stolpcema (Nace: bolj minimalističen): 1 pt tanka črta v barvi `BernaColor.border` namesto 4 pt sive palice; med vlečenjem modra. Prijem ostane cela vrzel med stolpcema. `ColumnResizeHandle.swift`.
- Drsniki v stolpcih skriti (`scrollIndicators(.hidden)` v `ColumnScroll`; Nace: preveč izstopajo). Da je več vsebine, kažeta zbledenji na robovih.
- Preverjeno: build, testi. Ni preverjeno: videz v živo.

## 2026-11-17 — Nov dan, ko je aplikacija odprta čez polnoč

- Nace: po 23.59 naj aplikacija sama preide na tekoči dan in nedokončane naloge naj pridejo zraven (Mac je zjutraj kazal prazen torek, 12 odprtih nalog je ostalo na ponedeljku). Vzrok: selitev je tekla samo ob zagonu in ob `scenePhase == .active`, kar se na Macu pri odprtem oknu čez noč ni sprožilo.
- `DayStore.startNewDay()` (premakne nedokončane, pokaže danes) ob sistemskem obvestilu `NSCalendarDayChanged` (polnoč ali zbujanje po njej), na Macu (`PlanningView`) in telefonu (`WorktidePhoneApp`). Nov test.
- Popravljeno isti dan: selitev ob zagonu (`DayStore.init`) je tekla, preden je bil `sync` nastavljen, zato premik dneva ni šel v iCloud in ga je naslednji prenos iz iClouda razveljavil (ena naloga se je vrnila na ponedeljek). `save()` zdaj čaka na `sync` in ob njegovi nastavitvi pošlje, kar se je spremenilo prej.
- Po prejemu sprememb z druge naprave (`DayStore.apply`) se nedokončane naloge prejšnjih dni znova premaknejo na danes in to gre v iCloud, da se napravi uskladita.
- Preverjeno: 36 testov, build obeh, na Macu po zagonu vse odprte naloge na torku. Telefon ni bil priključen, nova različica tam še ni nameščena. Ni preverjeno: prehod ob polnoči v živo, sinhronizacija premika na telefon.

## 2026-11-16 (8) — Telefon: projekti, poteg za brisanje, držanje za meni in premikanje

- **Odločeno (Nace):** naloge na telefonu so grupirane po projektih; tri različice postavitve na izbiro; držanje odpre meni naloge, premik prsta za vsaj 16 pt iz tega stanja meni zapre in naloga se premika po seznamu.
- **Tri postavitve** (`ProjectLayout` v `TodayView.swift`, izbirnik na vrhu zaslona, `@AppStorage("phoneProjectLayout")`, skrit med tipkanjem): 1 Cards (kartica na projekt z imenom nad njo, vsaka svoj »Add task«), 2 Sections (ena kartica, imena projektov kot naslovi v njej, »+« ob naslovu odpre polje za novo nalogo), 3 Tabs (vrstica čipov All / projekti; All je dosedanji seznam z imenom projekta pod nalogo). Ko Nace izbere, ostali dve in izbirnik odstrani.
- **Projekti:** »New project« pod seznamom (sistemsko opozorilo s poljem), držanje na imenu projekta → Rename / Delete; brisanje projekta z nalogami vpraša.
- **Naloge:** poteg v levo odkrije »Delete«, dolg poteg izbriše takoj (kot Reminders; `SwipeToDelete`, UIKit pan, ki navpično drsenje pusti seznamu). Držanje 0,4 s → meni (Rename, Delete); premik prsta → meni se zapre, naloga sledi prstu, črta pokaže, kam pade; spust jo prestavi, tudi v drug projekt (`TodayList`). Sistemski drag and drop odstranjen. Vrstica ni več `Button`, dotik še vedno opravi nalogo.
- V fokusu veljajo iste tri postavitve brez kartic, izbirnik je viden tudi tam (Nace: »tudi v start focus mi prikaži vse 3 opcije«); »New project« je v fokusu skrit.
- Popravek isti dan (Nace: seznam na telefonu ne drsi): SwiftUI kretnja držanja na vrstici (`LongPressGesture.sequenced(before: DragGesture)`) je seznamu vzela drsenje; zamenjana z UIKit `UILongPressGestureRecognizer` (`HoldPan`), dotik je `onTapGesture`. Ni preverjeno v živo.
- Odstopanje od Reminders: druge vrstice se med vlečenjem ne razmikajo (črta namesto vrzeli), seznam med vlečenjem ne drsi sam.
- Tipkovnica: seznam se zdaj ustavi ob polju skupine, v katero se tipka (`Slot.end`), ne več na koncu seznama.
- Preverjeno: build telefona, nameščeno na telefon. Ni preverjeno: nič v živo; UI testi niso bili pognani (simulator; testa iščeta »Add task«, ki ga je zdaj več ali ga v Sections ni) in jih bo treba prilagoditi izbrani postavitvi.
- Orb (Nace: obliki na Macu in telefonu nista sinhroni): koda na obeh izbere stopnjo iz `doneCount % 6`; napake ni najti, čaka na Nacetov opis razlike (barva ali samo valovanje).

## 2026-11-16 (7) — Priprava na App Store (točke 1–4)

- **Mac: App Sandbox** (`com.apple.security.app-sandbox`, `network.client` za iCloud) v `project.yml`. Podatki so zdaj v `~/Library/Containers/com.nacebertoncelj.worktide/Data/Library/Application Support/Worktide/`; `Resources/container-migration.plist` ob prvem zagonu premakne staro mapo `~/Library/Application Support/Worktide`. Na Nacetovem Macu se je selitev zgodila že ob zagonu testov (3 projekti, 32 nalog, datoteki nespremenjeni); kopija je v `build/data-backup-2026-11-16/`.
- **Mac: ikona** iz istega znaka kot telefon, na Macovem zaobljenem kvadratu s senco (824 pt v 1024 pt), vse velikosti v skupnem `AppIcon.appiconset`; Mac tarča zdaj vključuje `Resources/Assets.xcassets`.
- **Različica 1.0** (prej 0.1) za obe; Mac ima `ITSAppUsesNonExemptEncryption = NO`. `aps-environment` ostane `development`: Xcode ga ob izvozu za App Store sam zamenja s `production` (prej napovedana ročna sprememba ni potrebna in bi pokvarila razvojni podpis).
- **Politika zasebnosti** v angleščini (predpostavka Claude: aplikacija je angleška in javna): `../apps-legal/worktide/` (`privacy-policy.md`, `index.html`). Ni commitana ne objavljena.
- Preverjeno: build obeh, 35 testov v peskovniku, podpis ima sandbox, ikona in različica 1.0 sta v zgrajeni aplikaciji, Mac aplikacija teče s preseljenimi podatki, nameščeno na telefon. Ni preverjeno: videz ikone v Docku, sinhronizacija iz peskovnika v živo, arhiv za App Store.
- Ostane Nacetu: CloudKit shema v produkcijo, zapis v App Store Connect s posnetki zaslona, objava politike (push v `apps-legal`), arhiv in oddaja.

## 2026-11-16 (6) — Mac: stolpca drsita vsak zase

- Nace: Tasks naj drsi posebej, drsni okvir od vrha najvišje kartice do dna okna, kartice drsijo pod naslovom »Tasks«. Narejeno za oba stolpca (predpostavka Claude: tudi Schedule, sicer bi bil v nizkem oknu odrezan): pas z orbom in naslova stojijo, kartice drsijo v `ColumnScroll` (`PlanningView.swift`). Okvir je ob straneh 24 pt širši od stolpca, da sence kartic niso odrezane. Pod naslovom kartice mehko zbledijo (Nace: »da, probajva«): zbledenje raste s prvimi 24 pt drsenja, v mirovanju ga ni, da je prva kartica cela; enako na dnu okvirja, dokler je spodaj še kaj vsebine (Nace: »enako naredi na spodnji strani«); lastna maska, ker Berna `bernaScrollEdgeFade` zbledi oba robova ves čas.
- Ozko okno (stolpca drug pod drugim) ostane, kot je bilo: drsi celo okno.
- Preverjeno: build, 35 testov. Ni preverjeno: videz in drsenje v živo, klik ob karticah (odznači nalogo), vlečenje naloge na razpored med drsenjem.

## 2026-11-16 (5) — Seznam na telefonu malo višje

- Telefon (Nace: seznam naj se v fokusu in zunaj njega začne malo višje): okvir seznama se začne 32 pt višje, `PhoneMetrics.band = orb - 16` (prej `orb + 16`; najprej 16 pt, Nace: »still a bit higher«). Zgornjih 24 pt zbledenja seznama zdaj sega v okvir orba.
- Nace: ko je iPhone priključen, se ne zaganja simulator; različica se namesti na telefon in jo preveri sam.
- Preverjeno: build, nameščeno na telefon. Ni preverjeno: videz (v fokusu in zunaj njega), UI testi niso bili pognani.

## 2026-11-16 (4) — Ozko okno na Macu

- Polje za novo nalogo (Nace: včasih so bili potrebni trije kliki, da se je zaprlo): zapre ga vsak levi klik zunaj vrstice polja, kjerkoli v oknu (tudi na drugi kartici, pasu z orbom ali praznem dnu okna); vpisano se shrani. Prej je delovalo samo ozadje med karticami. Obvestilo `confirmTyping` odstranjeno. Ni preverjeno v živo.
- Ko je okno preozko za dva stolpca (vsebina pod 788 pt), gre Schedule pod Tasks (Nace: »Stolpca drug pod drugim«); ročaj med stolpcema je takrat skrit. Najmanjša širina okna je zdaj 488 pt (prej 836 pt), zato vsebina v polovici zaslona ni več odrezana. `PlanningView.swift`.
- Popravek isti dan: širina se meri na zunanjem okvirju okna, ne na ScrollView (ta se razširi z vsebino, zato se je meritev ujela pri 904 pt in stolpca se nista zložila).
- Preverjeno: build, 35 testov, izmerjeno v zagnani aplikaciji (okno 795 pt → vsebina 747 pt → zloženo). Ni preverjeno: videz v živo, posebej pas z orbom pri najožjem oknu.

## 2026-11-16 (3) — Končno ozadje, izbirnik odstranjen

- Mac: Edges (modra levo spodaj, vijolična desno, turkizna spodaj). Telefon: Corners (modra levo zgoraj, vijolična desno spodaj). `WorktideBackdrop.swift`; barve so Berna tokeni `cloudBlue/Violet/Teal`.
- Kartice: `BernaGlassSurface` je zdaj povsod ista prosojna podlaga (`glassTint`) z robom, brez sistemskega stekla, da sta Mac in telefon enaka.
- Izbirnik in `CardLooks.swift` odstranjena. Meni po meri na obeh napravah (`Shared/WorktideMenu.swift`).

## 2026-11-16 (2) — Samo Edges, svoj meni na Macu, premikanje na telefonu

- Izbirnik ima le še A4 Edges in E1–E5 (privzeto A4). Edges ozadje ostane tudi v fokusu na telefonu.
- Mac: kartice rišejo svoje prosojno ozadje (sistemsko steklo v neaktivnem oknu posivi). Token `glassTint` v Berni.
- Mac: desni klik odpre Worktidov meni (`WorktideMenu.swift`), ne sistemskega.
- Telefon: task premakneš tako, da ga držiš in povlečeš na drug task.

## 2026-11-16 — Seznam v fiksnem okvirju, različice Edges

- Telefon: seznam je v fiksnem okvirju pod orbom; zgoraj in spodaj enak fade. Orb ni več zamegljen (seznam ga ne prekriva).
- Izbirnik: dodanih 5 različic Edges (E1 Corners, E2 Soft, E3 Sides, E4 Bottom, E5 Cool); A4 Edges ostane. Nace izbira.

## 2026-11-15 (2) — pet smeri za elegantnejše kartice na Macu

**Naloga (Nace, referenca: temna kartica s prosojnim modrim sijajem):** kartice so videti sive, ne kot elegantne prosojne Liquid Glass komponente; morda manjka ozadje, ki bi prosojnost pokazalo. Pet predlogov za Mac, zmagovalec pride tudi na telefon.
**Narejeno:** `Sources/Mac/CardLooks.swift` (eksperiment, barve brez žetonov): `CardLook` Now / 1 Ink / 2 Aurora / 3 Orb light / 4 Frost / 5 Grid, `WorktideCard` namesto `BernaCard` v Mac oknu, `CardSurface` (tudi pas z orbom ohrani črno), `WindowBackdrop` (ozadje okna) in plavajoči preklop »OPTION« na dnu okna (`@AppStorage("cardLook")`, privzeto Now). 1 Ink: modri sijaj zadaj, motna kartica z modrim odtenkom zgoraj in svetlim zgornjim robom. 2 Aurora: barvni oblaki zadaj, prava Liquid Glass kartica (macOS 26). 3 Orb light: brez stekla, skoraj črne kartice, rob ujame modro luč iz smeri orba. 4 Frost: brez barve, siv preliv in tanko motno steklo. 5 Grid: mreža in sijaj zadaj (kot v referenci), temno modre kartice s prelivom.
**Odstopanje:** smeri 1, 2, 4 in 5 kršijo Berna pravilo 4 (kartice so trdne, steklo samo za plavajoče kontrole); ko Nace izbere, se odloči, ali se pravilo spremeni za vse Berna aplikacije ali je Worktide izjema.
**Preverjeno:** build, 35 testov Mac. **Ni preverjeno:** videz (posnetek zaslona na Macu ni dovoljen).
**Krog 2 (isti dan, Nace: najbolj mu je všeč Aurora, a barve ozadja so premočne, posebej nad Tasks, kjer barva takoj konča ob kartici z orbom):** Ink, Orb light, Frost in Grid odstranjeni; ostane prvotna Aurora za primerjavo in pet mehkejših različic: A1 Soft (tretjina moči, širši oblaki), A2 Low (oblaki samo nizko za seznami, zbledijo pred pasom z orbom), A3 Open band (kot A1, pas z orbom je 78 % črn, da oblaki rahlo prosevajo in ne končajo ob robu), A4 Edges (oblaki na robovih in v kotih, sredina črna), A5 Mist (en sam hladen sivo-moder oblak, zelo rahel). Preverjeno: build. Ni preverjeno: videz.
**Izbira in pas (isti dan, Nace):** klik zunaj kartic (prazno ozadje okna, pas z orbom) odznači nalogo; klik na prazen del kartice je ne. V videzih Aurora je pas z orbom stekleni kot kartice, ne več črn; zato je bila A3 Open band enaka A1 in je odstranjena. Preverjeno: build, 35 testov. Ni preverjeno: klik in videz v živo.
**Mist izbran, tudi na telefonu (isti dan, Nace: »I like mist the best. Now apply same design style/principles to the mobile app«):** skupna koda `Sources/Shared/MistStyle.swift` (`MistBackdrop`: en rahel hladen sivo-moder oblak, velikost glede na zaslon; `GlassSurface`: Liquid Glass na iOS/macOS 26, sicer material s svetlim zgornjim robom in senca). Mac: Mist je privzet videz, preklop in ostale možnosti ostanejo do Nacetove odločitve. Telefon: seznam na steklu (`GlassList`, kot `BernaSection` z ločnicami), pas z orbom stekleni, ozadje Mist; v fokusu ozadje ostane čisto črno. Preverjeno: build obeh, 35 testov Mac, oba UI testa tipkovnice (razmak 74 pt, premik v enem koraku), posnetek telefona v simulatorju. Ni preverjeno: na telefonu, videz Maca.
**Brez kartice za orbom, brez preklopa, novo Berna pravilo (isti dan, Nace):** na telefonu pas z orbom nima več kartice, orb lebdi na ozadju; Mac pas ostane steklen (ni bilo jasno, ali »mirrored« velja tudi za Mac; vprašano). Preklop na Macu in vsi poskusni videzi odstranjeni (`CardLooks.swift` izbrisan), Mist je edini videz. Nace: »pravilo naj postane oboje v kombinaciji: steklo/background«: v Berna paketu nova `BernaBackdrop` / `.bernaBackdrop()` in `BernaGlassSurface` ter žetoni `mistCloud`, `glassEdgeTop`, `glassEdgeBottom`, `glassShadow`; pravilo 4 v SKILL.md, README, BernaGlass.swift in `components/README.md` se glasi »steklo in ozadje vedno skupaj«. Worktide uporablja te Berna komponente (lastni `MistStyle.swift` izbrisan). Preverjeno: build Berna za iOS, obeh aplikacij, 35 testov Mac, posnetek telefona. Ni preverjeno: na telefonu, videz Maca. Kopija skilla ni osvežena.
**Vidna barva ozadja (isti dan, Nace: »poleg seethrough liquid glass kartice apliciraš tudi bg color«; zapomni si in prilagodi navodila):** Mist je bil tako rahel, da je zaslon ostal videti črn. Berna `BernaBackdrop` ima zdaj osnovo `BernaColor.backdrop` (temno: #0C1018, svetlo: #E9ECF3) in mehkejši, a viden oblak `mistCloud` na sredini zaslona. Pravilo dopolnjeno v SKILL.md (barva ozadja mora biti vidna na prvi pogled, a mehka), `components/README.md`, `colors.json`; shranjeno v spomin. Preverjeno: posnetek telefona v simulatorju, build Berna, 35 testov Mac. Ni preverjeno: na telefonu in Macu v živo.
**Izbirnik nazaj, na obeh napravah (isti dan, Nace: barvno ozadje mu na telefonu ni všeč; »bring back latest version section … on mobile as well so that I can choose both«):** skupna `Sources/Shared/CardLooks.swift`: Now, Aurora, A1 Soft, A2 Low, A4 Edges, A5 Mist (privzeto) in Tinted (Berna backdrop z vidno barvo). Velikosti oblakov so deleži daljše stranice zaslona, da sta Mac in telefon enaka. Izbira se hrani posebej na vsaki napravi. Mac: preklop na dnu okna, pas z orbom črn v »Now«, sicer steklen. Telefon: preklop pod statusno vrstico (drsi vstran), skrit med tipkanjem in v fokusu; orb brez kartice v vseh videzih. Berna paket (`BernaBackdrop` z vidno barvo, pravilo, spomin) ostane, kot je, dokler Nace ne izbere. Preverjeno: build obeh, 35 testov Mac, posnetek telefona. Ni preverjeno: Mac in telefon v živo.

## 2026-11-15 — zbledenje seznama pod gumbom

**Narejeno (Nace: seznam naj počasi zbledi za gumbom, kot v design systemu):** na telefonu uporabljen Berna `bernaScrollEdgeFade` (vzorec »list under fixed content« iz Motion recorderja), pred orbom, da orb ostane cel. Zbledenje je 48 pt (`PhoneMetrics.listFade`) pod gumbom »Start focus« in pod statusno vrstico; med tipkanjem samo 16 pt (razmak nad tipkovnico), da vrstica, v katero se tipka, ni zbledela. Konec vsebine je podložen z enako dolžino. Simulator je bil v svetli temi, ker ima svojo nastavitev videza; preklopljen na temno.
**Samo temna tema na telefonu (isti dan, Nace):** `.preferredColorScheme(.dark)` na korenu telefonske aplikacije; to je izjema od Berna pravila »obe temi«, ki jo je Nace izrecno zahteval. Svetla tema, ki jo je Nace videval, je bil testni simulator iPhone 17e (svetel), ki se je med mojimi UI testi odpiral v oknu Simulatorja. **Drsenje:** novi UI test `ScrollTests` povleče seznam in preveri premik; uspel (prva vrstica 416 → 4 pt), drsenje deluje.
**Preverjeno:** posnetka v simulatorju iPhone 17e (mirovanje: seznam zbledi nad gumbom; tipkanje: vrstica ni zbledela), oba UI testa (razmak 74 pt pri prvem dotiku in pri osmih nalogah; pot polja ob dvigu tipkovnice brez postanka). Nameščeno v simulator iPhone 17 in na telefon. **Ni preverjeno:** na telefonu.

## 2026-11-13 — fokus, CloudKit, Screen Time

**Odločeno (Nace):** sinhronizacija prek CloudKit; fokus je eno stanje za Mac in telefon, gumb je na obeh; »Start focus« orb poveča za 15 % in ga zbudi, zunaj fokusa je orb v novem mirnem stanju, seznam nalog se v fokusu umiri, »Add task« postane terciaren.
**Narejeno:**
- *Orb:* mirno stanje zunaj fokusa (manjši, temnejši, počasen; `intensity` 0,275 iz Still Focused shaderja) in aktivno v fokusu, natanko 15 % večji; prehod je mehak. Faze po obkljukanih nalogah ostanejo v obeh stanjih. Okvir orba je povečan, da mirni orb ohrani prejšnjo velikost (telefon 322 pt, Mac 154 pt).
- *Fokus na telefonu:* zaslon postane črn v obeh temah, seznam izgubi kartico, ločnice, imena projektov in barvo kljukic, besedilo je manjše in sivo; »Add task« je majhen in siv; »End focus« je gumb brez polnila.
- *Fokus na Macu:* gumb »Start focus« / »End focus« v pasu deluje, orb sledi stanju. Okno se v fokusu ne spremeni (predpostavka Claude).
- *CloudKit* (`Sources/Shared/CloudSync.swift`, `CKSyncEngine`, zasebna baza, cona `Worktide`): vsak projekt in naloga je svoj zapis, fokus je zapis `state`. Ob prvem srečanju naprava najprej prebere iCloud; če tam že je plan, primeri sveže namestitve izginejo. Ob hkratni spremembi iste naloge zmaga zadnja. Oddaljena sprememba izprazni razveljavi. Mac je registriran v razvijalskem računu, obe tarči imata iCloud entitlement.
- *Screen Time* (`Sources/iPhone/FocusShield.swift`): prvi »Start focus« vpraša za dostop in odpre sistemski izbirnik aplikacij; izbira se spremeni z gumbom ob »Start focus«. Zaklep sledi stanju fokusa, torej tudi, ko fokus začne Mac. Sistemski zaščitni zaslon (brez lastnih razširitev).
**Preverjeno:** build obeh, 35 testov (4 novi za sinhronizacijo), nameščeno na telefon; Mac je naložil 4 naloge v iCloud in telefon jih je prejel (primerjava datotek obeh naprav). **Ni preverjeno:** videz fokusa in orba v živo, sprotna sinhronizacija v obe smeri (obvestila iClouda), fokus z Maca na telefon, Screen Time dialog in zaklep.
**Napaka med delom:** prva CloudKit različica je Mac aplikacijo sesuvala ob zagonu (klic v `CKSyncEngine` iz njegovega povratnega klica); Nace je videl »Worktide quit unexpectedly«. Popravljeno z ločenim opravilom.
**Odprto:** shema CloudKit je samo v razvojnem okolju, pred TestFlight jo je treba objaviti v produkcijo (CloudKit Console); Mac za App Store potrebuje App Sandbox; prošnja za Family Controls (Distribution) pri Applu še ni oddana; če ima sveža namestitev s primeri tudi lastne naloge, jih prvi prenos iz iClouda izbriše skupaj s primeri.
**Screen Time izklopljen za prvo različico (isti dan, Nace):** prva različica gre v App Store brez zaklepanja aplikacij, zaklepanje pride s posodobitvijo po Applovi odobritvi. Koda ostane v `FocusShield.swift` za zastavico `SCREEN_TIME`; zastavica in entitlement sta v `project.yml` zakomentirana. Gumb s ključavnico in dialog za dostop sta s tem izginila. Preverjeno: build, podpisan build nima `family-controls`, nameščeno na telefon. To nadomešča odločitev z 2026-11-11 »Screen Time je obvezen za prvo različico«.
**Tipkovnica na telefonu (isti dan, Nace):** Return doda nalogo in zapre tipkovnico (prej je ostala odprta za naslednjo); v vrstici je »x« za preklic; poteg po seznamu zapre tipkovnico (vpisano se shrani); gumb »Start focus« ostane na dnu zaslona pod tipkovnico. Preverjeno: build, nameščeno. Ni preverjeno: v živo.
**Vnos kot v Notes (isti dan, Nace, posnetek `~/Downloads/Servis.png`):** med tipkanjem je desno zgoraj okrogel gumb s kljukico (accent), ki potrdi in zapre tipkovnico; Return na tipkovnici doda nalogo in ostane za naslednjo; »x« v vrstici je odstranjen. To nadomešča »Return zapre tipkovnico« iz prejšnjega vnosa. Preverjeno: build, nameščeno. Ni preverjeno: v živo.
**Skeleton (isti dan, Nace: skeleton za nalaganje na Macu, telefonu in v Berna):** v Berna paketu nova `BernaSkeleton` (črta, krog, blok; utripa z `BernaMotion.skeletonPulse`, pod Reduce Motion miruje) in `BernaSkeletonRow`; zapisano v README, skillu, `motion.json` in showcase. V Worktide se pokaže, ko sveža namestitev čaka na prvi odgovor iClouda (`DayStore.isLoading`, največ 8 s): namesto primerov so skeletoni v seznamu nalog, urniku in števcih (Mac) ter v seznamu (telefon). To je edino pravo nalaganje v aplikaciji; ob običajnem zagonu so podatki takoj tu. Preverjeno: build obeh + Berna za iOS, 35 testov. Ni preverjeno: videz v živo (na obstoječi namestitvi se ne pokaže). `web/index.html` v Berna skeletona še nima.
**Zagonska animacija, tri različice (isti dan, Nace: všeč sta mu Netflix in Shazam; logotip razstavljen na dele; tri vrste na izbiro):** v Berna paketu nov »staged launch« (`bernaLaunch(background:timing:mark:)`, stopnje rest → intro → exit; opis v `motion/launch.md`). Worktide znak je izrisan iz delov v `Sources/Shared/WorktideLaunch.swift` (krog, kljukica, trije obroči), `LaunchStyle`: **Ripple** (krog utripne, kljukica se nariše, obroči se razširijo in ostanejo), **Tunnel** (obroči se prikažejo, kamera se bliža, obroči letijo mimo) in **Pulse** (trije utripi, vsak pošlje obroč, ki izgine). Vse se končajo tako, da se krog odpre v aplikacijo. Statični zagonski zaslon kaže samo krog s kljukico. Na telefonu je Tweaks konzola (desno spodaj) z izbiro in »Replay«; Mac ima Ripple in zdaj prvič zagonsko animacijo. Preverjeno: build obeh, 35 testov, nameščeno. Ni preverjeno: videz in tekočnost v živo. Odprto: Nace izbere; nato konzolo odstraniti pred objavo.
**Ripple izbran in univerzalen (isti dan, Nace: »Make ripple the default animation across all berna apps«, »You can remove others«):** v Berna paketu je `BernaLaunchStyle.ripple` nov privzeti slog `bernaLaunch(logo:)` (utrip logotipa, trije obroči v barvi logotipa, velikost iz izmerjenega logotipa, nato odpiranje v aplikacijo); zapisano v `motion/launch.md`, `motion.json`, SKILL.md (pravilo 3) in README. V Worktide sta Tunnel in Pulse ter Tweaks konzola izbrisana; Worktide obdrži znak iz delov (zaradi risanja kljukice) z enakimi številkami kot Ripple. Preverjeno: build Worktide obeh + Berna za iOS, 35 testov, nameščeno. Ni preverjeno: splošni Ripple v živo na drugi aplikaciji. Motion recorder ga dobi ob naslednjem buildu; **Still Focused ima izrecno `.zoomThenFade`** (večbarvni logotip) in ni spremenjen, Nace odloči.
**Orb miruje za seznamom (isti dan, Nace):** orb na telefonu ni več v drsnem seznamu, ampak stoji za njim; ko tipkovnica dvigne seznam ali ga uporabnik povleče, seznam zdrsne čez orb, orb pa se rahlo zamegli (do 8 pt, sorazmerno s tem, koliko je prekrit). Preverjeno: build, nameščeno. Ni preverjeno: v živo, posebej zameglitev Metal pogleda.
**Vrstica za novo nalogo (isti dan, Nace):** med tipkanjem je levo prazen krogec namesto »+« (kot na Macu), desno pa spet »x« za preklic (zavrže vpisano). Kljukica desno zgoraj in Return ostaneta. Preverjeno: build, nameščeno. Ni preverjeno: v živo.
**»from Berna« (isti dan, Nace, vzor WhatsApp `~/Downloads/IMG_0772.PNG`; pravilo za vse Berna aplikacije):** Berna paket ob vsaki zagonski animaciji (vsi slogi in staged) na dnu izpiše »from« in »Berna« v barvi logotipa; pojavi se ob začetku animacije in izgine tik pred odpiranjem. Pravilo je v SKILL.md (3), `launch.md` in README. Besedilo, ker datoteke z Berna logotipom ni (mapa `assets/logo` je prazna). Statični zagonski zaslon podpisa ne more pokazati. Preverjeno: build Worktide obeh + Berna za iOS, nameščeno. Ni preverjeno: v živo.
**Logotip v podpisu (isti dan, Nace: »nisi uporabil logotipa ampak tekst, popravi«, »izvozi logotipe iz Figme in jih shrani v BernaDigital«):** podpis zdaj kaže »from« in Berna logotip (znak + napis) kot sliko `BernaLockup` v Berna paketu. Logotip je bitna slika, izrezana iz Instagram naslovnice »Meet Berna«, ker Figma konektor (račun devleet) nima dostopa do datoteke z vektorjem (`mpQnavS2qQ6mUDeEVprhFb`); kopiji `oUobOWlKRp35YP8KxudRta` in `HUiJj8W4ypYRQoQ06eS3X8` logotipa nimata več. Datoteke so shranjene v `~/Coding/BernaDigital/Brand/Berna-logo/` (README). Preverjeno: build, slika je v paketu aplikacije, nameščeno. Ni preverjeno: videz v živo. Odprto: vektorski izvoz iz Figme.
**Pravi logotip: BernaDigital (isti dan, Nace: podjetje je BernaDigital, ne Berna; povezava na Figma stran »Berna« v datoteki `oUobOWlKRp35YP8KxudRta`):** iz Figme izvoženi vektorji (vodoravni in navpični logotip, znak, napis; črni in beli SVG, očiščeni ozadja Figma strani) v `~/Coding/BernaDigital/Brand/BernaDigital-logo/` z README. V Berna paketu je bitna slika `BernaLockup` zamenjana z vektorjem `BernaDigitalLockup`; podpis je »from« + BernaDigital logotip. Dokumentacija in spomin popravljena na BernaDigital. Preverjeno: build obeh + Berna za iOS, predogled SVG, nameščeno. Ni preverjeno: videz v živo.
**Return brez poskoka (isti dan, Nace: seznam ob prehodu v novo vrstico za trenutek zdrsne pod tipkovnico in nazaj):** enovrstično polje je ob Return oddalo tipkovnico in jo takoj dobilo nazaj. Polje za novo nalogo je zdaj večvrstično (`axis: .vertical`), Return pride kot prelom vrstice, ki doda nalogo; tipkovnica ostane. Preverjeno: build, nameščeno. Ni preverjeno: v živo.
**Enak razmak do tipkovnice (isti dan, Nace):** med dodajanjem nalog konec seznama vedno stoji 16 pt nad tipkovnico: ko se tipkovnica dvigne in po vsaki dodani nalogi se seznam pomakne na svoj konec; prostor za gumb »Start focus« se med tipkanjem ne šteje. Preverjeno: build, nameščeno. Ni preverjeno: v živo.
**Popravek razmaka in prvi UI test (isti dan, Nace: po Return se nova vrstica spet skrije za tipkovnico):** prvi poskus (`ScrollViewReader.scrollTo`) ni deloval. Zdaj `ScrollPosition.scrollTo(edge: .bottom)` po vsaki dodani nalogi. Dodana tarča `WorktidePhoneUITests` (`UITests/AddTaskKeyboardTests.swift`): v simulatorju doda 8 nalog in meri razmak med poljem in tipkovnico; uspel, razmak 74 pt pri vseh osmih. Zagon: `xcodebuild -scheme WorktidePhone -destination 'platform=iOS Simulator,…' -only-testing:WorktidePhoneUITests -allowProvisioningUpdates test` (s podpisom, sicer se aplikacija zaradi iCloud entitlementa sesuje). Preverjeno: UI test v simulatorju iPhone 17, nameščeno na telefon. Ni preverjeno: na pravem telefonu.
**Razmak ob prvem dotiku »Add task«, prekinjeno (isti dan):** Nace: ob prvem dotiku se seznam dotika tipkovnice namesto 16 pt razmaka. Sledilo je okoli deset krogov popravkov in testov, Nace je delo prekinil (»pošteno loopaš«). **Stanje kode (NI nameščeno na telefon, telefon ima različico s `ScrollPosition`):** `ScrollViewReader` s sidrom `listEnd` na koncu vsebine; seznam gre na konec po dodani nalogi, ob `keyboardDidShow` in vsakič, ko se drsenje umiri (`onScrollPhaseChange`), če je polje odprto; fokus polja se zahteva v dotiku. **Dokazano:** v svežem simulatorju iPhone 17e je razmak ob prvem dotiku 74 pt, enako kot med dodajanjem v prejšnjih meritvah. **Ni dokazano:** dodajanje osmih nalog s to zadnjo kodo; obnašanje na telefonu. **Nauk o testu:** simulator, v katerega je UI test tipkal (`typeText`), ne pokaže več programske tipkovnice (okvir tipkovnice je zunaj zaslona, y = 952 na zaslonu višine 874), zato so bile vse meritve »po ponovnem odprtju« neveljavne; test `testFirstTapOnALongListLeavesTheSameGap` poganjaj v simulatorju, v katerem še ni bilo tipkanja, z `-parallel-testing-enabled NO`. Test dodajanja ima po mojih spremembah oslabljeno preverjanje ponovnega odprtja (`reopened = gaps.last`), popraviti.
**Zaključek razmaka (isti dan, po Nacetovem »da«):** oba UI testa enkrat v svežem simulatorju iPhone 17e: prvi dotik 74 pt, dodajanje osmih nalog 74 pt pri vseh. Test dodajanja spet preverja samo dodajanje. Različica nameščena na telefon. Ni preverjeno: na telefonu.
**Premik v enem koraku (isti dan, Nace: seznam se ob odprtju premakne v dveh kratkih korakih):** meritev poti polja v testu (`FIELDPATH`) je pokazala postanek 28 pt pod končnim mestom (iOS-ov premik), nato moj popravek po `keyboardDidShow`. Dodan sprožilec ob `isTyping` (začetek dviga tipkovnice): po popravku je polje že ob prvem vzorcu na končnem mestu, brez postanka. En poskus, izmerjen pred in po. Preverjeno: oba UI testa v simulatorju iPhone 17e, nameščeno. Ni preverjeno: na telefonu.
**Naslednji korak:** Nace preizkusi fokus in sinhronizacijo na obeh napravah; odda prošnjo za Family Controls (Distribution).

## 2026-11-11 (3) — prva iPhone različica na telefonu

**Narejeno (Nace: Mac mu je všeč, želi zgraditi še na iPhone, pregledati stanje in nato končati za App Store):** tarča `WorktidePhone` z enim zaslonom (orb na črnem, števec, seznam nalog dneva s kljukico, onemogočen »Start focus«), zaslon ostane prižgan. `OrbView` in barve teme prestavljeni v `Sources/Shared`; primeri na telefonu nimajo Mac namigov. Ikona 1024 px in zagonski logo narejena iz Nacetovega znaka (izvozi v `~/Downloads/Worktide-logo` so 692 px in z zaobljenimi vogali, zato neuporabni za App Store). V Berna paketu je `bernaDividerInset` javen (lastne vrstice v `BernaSection`). Podrobnosti v ONBOARDING §3.
**Preverjeno:** build za iPhone, nameščeno in zagnano na Nacetovem iPhonu 13; build Mac + 31 testov. **Ni preverjeno:** videz na telefonu (posnetka nimam), svetla tema, orb v živo.
**Odstopanja / predpostavke:** seznam kaže vse naloge dneva, ne samo razporejenih; podatki so lokalni (telefon ne vidi nalog z Maca); ikona ima nekoliko svetlejši preliv kot izvirna ploščica.
**Popravki po pregledu na telefonu (isti dan, Nace):** okvir okoli orba in števec »X of Y tasks done« odstranjena, orb 25 % večji (280 pt). Urejanje na telefonu: »Add task« kot zadnja vrstica (Return doda in ostane), pritisk in držanje na nalogi → Rename / Delete; nove naloge so brez projekta in brez ure (predpostavka Claude). Preverjeno: build, nameščeno in zagnano na telefonu. Ni preverjeno: tipkanje in meni v živo.
**Odločeno (Nace):** urejanje na telefonu da; **Screen Time je obvezen za prvo različico**, na Applovo odobritev se počaka.
**Naslednji korak:** Nace odda prošnjo za Family Controls (Distribution) za `com.nacebertoncelj.worktide`; odločitve: način sinhronizacije, kako deluje fokus (katere aplikacije, koliko časa, kako se konča), gumb »Start focus on iPhone« na Macu. Nato prenos Screen Time iz Still Focused.

## 2026-11-11 (2) — koncentrični radiji

**Narejeno (Nace: zaobljenost označene vrstice se ne ujema s kartico; »naj bo koncentrični radij koncept uporabljen po celotnem design systemu berne«):** v Berna paketu nov `BernaRadius.concentric(in:inset:)` (radij vsebnika − odmik, najmanj `sm`) in pravilo v README, SKILL.md (trdo pravilo 8) in `radii.json`. V Worktide ima označena vrstica naloge in hover na »Add task« radij 16 namesto 8 (`WorktideMetrics.rowRadius`, odmik `rowInset` 8 v kartici 24). Pregled obstoječih komponent: composer (krog 18 pri odmiku 6), okvirji v urniku (8 pri odmiku 16), `BernaStatTile` v kartici in `BernaThumbnail` v `BernaInsetGroup` pravilu že ustrezajo, zato niso spremenjeni.
**Preverjeno:** build Worktide + 31 testov, build Berna za iOS. **Ni preverjeno:** videz v živo (Nace je po prvem popravku sporočil »ni še zrihtano«; vzrok ni potrjen: stara različica ali skoraj kapsulasta vrstica, 36 pt visoka z radijem 16).
**Veriga v vrstici naloge (isti dan, Nace: »prilagodi da bo ustrezen radij aktivno kliknjenega taska«):** kartica 24 → označena vrstica 16 (odmik 8) → oznaka »Start 10:00« 8 (odmik 8, prej kapsula z odmikom 4 do desnega roba). Predpostavka Claude: radij vrstice ostane 16, prilagodi se oznaka; druga možnost je vrstica kot kapsula (18), ki pa se ne ujema s kartico. Preverjeno: build. Ni preverjeno: videz v živo.
**Označena vrstica kot kapsula (isti dan, Nace: »pusti oznako kot je«, moti ga modri pravokotnik označene naloge):** oznaka »Start« je spet kapsula; modra podlaga označene vrstice (in hover, tudi na »Add task«) ima radij 18 = pol višine vrstice, torej kapsula s skupnim središčem z oznako (10 + odmik 8). Od kartice odstopa za 2 pt (po pravilu 16). Predpostavka Claude, ni potrjeno. Preverjeno: build. Ni preverjeno: videz v živo.
**Ugotovitev (isti dan):** Nacetovi posnetki so bili ves čas iz aplikacije, zagnane ob 12:51, torej brez današnjih popravkov radija (še radij 8). Ugibanje s kapsulo (18) je zato umaknjeno: označena vrstica ima spet radij 16 po pravilu, oznaka »Start« je kapsula z odmikom 8 do konca vrstice. Preverjeno: build. Ni preverjeno: videz v živo.
**Odmik v vrstici (isti dan, Nace: levo od ročaja manjka prostora, ker je radij izrazit):** vsebina vrstic v kartici nalog (naloga, glava projekta, ločnica, »Add task«, nova naloga) ima vodoravni odmik 8 namesto 4 (`WorktideMetrics.rowPadding`); stolpci ostanejo poravnani. Preverjeno: build, aplikacija znova zagnana. Ni preverjeno: videz v živo.
**Odprto:** `BernaInsetGroup` (radij 20) v `BernaPanel` (24, odmik 20) pravilu ne ustreza (dalo bi 8); puščeno, ker je med njima glava panela in bi sprememba vidno spremenila Motion recorder. Nace odloči. Kopija skilla v `~/.claude/skills` ni osvežena (`scripts/install-skill.sh`); spremembe v Berna paketu niso commitane.

## 2026-11-11 — UX seznam 1–9 naenkrat

**Narejeno (Nace: »DO all 1-9 suggestions at once«):** 1 shranjevanje (JSON v Application Support), 2 razveljavi/uveljavi za vsako spremembo, 3 nedokončane naloge gredo na danes + »Move to Next Day / Today«, 4 prekrivajoče naloge ena ob drugi, 5 projekti: preimenuj, gor/dol, izbriši, 6 ročni vrstni red nalog z vlečenjem (tudi med projekti), 7 obvestilo »These are examples« z »Clear examples«, 8 meni Task s tipkami in izbira naloge, 9 okno Settings (ure dneva, dolžina naloge, nedokončane naloge, videz) in gumb zanj. Podrobnosti v ONBOARDING §3.
**Preverjeno:** build v Xcode, 29 testov (pravila dneva, shranjevanje, razveljavi, prenos dni, vrstni red, projekti), statičen izris postavitve. **Ni preverjeno:** vse v živo – vlečenje za vrstni red, tipke v meniju (posebej ↑ ↓ ↩ brez modifikatorja), okno Settings, razveljavi v meniju Edit.
**Odstopanja / predpostavke:** naloga ob prenosu na drug dan izgubi uro; ročni vrstni red nadomešča razvrščanje po uri; brisanje projekta izbriše njegove naloge na vseh dnevih; Settings uporablja Berna vrstice v velikosti iOS (17 pt), ker Berna še nima Mac različice.
**Popravka po Nacetovem pregledu (isti dan):** ročaja na okvirju v urniku sta v `textPrimary` (premalo kontrasta); `BernaSection`/`BernaRow` imata na macOS sami Mac velikosti (13 pt, vrstica 40, radij `md`; `BernaListMetrics` v paketu), zato so nastavitve manjše. Preverjeno: build Worktide + 29 testov, build Berna za iOS. Ni preverjeno: videz v živo.
**Naloge brez projekta (isti dan, Nace):** `projectID` je neobvezen; na vrhu Tasks stalna kartica brez naslova za samostojne naloge; prazno stanje »No projects yet« je odstranjeno; ⌘N brez izbire doda samostojno nalogo; okvir v urniku za samostojno nalogo kaže samo uro. Preverjeno: build, 30 testov, statičen izris (prazno in s primeri).
**Tri možnosti dodajanja (isti dan, Nace: trenutni način ni dovolj prefinjen):** preklop A/B/C v orodni vrstici (`AppSettings.addingStyle`, začasno). A = eno polje na vrhu (`QuickAdd`: »Call Ana 14:00 #Vilintra«, predogled pod poljem, čipi projektov); B = prazna vrstica na koncu vsakega seznama + prazna kartica za nov projekt; C = gumb »Add« s panelom (ime, projekt, urnik). Star način (gumb → polje) je odstranjen. Preverjeno: build, 36 testov, statičen izris vseh treh. Ni preverjeno: tipkanje in fokus v živo. Med delom je en moj test sesul testnega gostitelja (pogovorno okno »Worktide quit unexpectedly« pri Nacetu); test popravljen, aplikacija sama se ni sesula.
**Nace izbral smer »inline« (isti dan):** polje na vrhu in panel »Add« sta izbrisana (tudi `QuickAdd`). Preklop A/B/C so zdaj tri različice dodajanja na mestu: A `endRow` = prazna vrstica na koncu vsakega seznama; B `insert` = nič praznega, pod kazalcem med nalogama se pokaže črta s »+«, klik odpre vrstico točno tam (prazen seznam kaže »New task«, projekt je gumb »New project«); C `detailed` = vrstica na koncu, ki med tipkanjem odpre izbiro ure (brez / naslednji prosti termin) in dolžine. Preverjeno: build, 31 testov, statičen izris. Ni preverjeno: fokus, hover med vrsticami in izbire v živo.
**Dodana prva različica kot možnost (Nace):** preklop je zdaj Original / A / B / C; »Original« = gumb »Add task« pod vsakim seznamom, ki postane polje z »Done«, in gumb »New project« ob naslovu. Preverjeno: build, 31 testov.
**Popravki različice Original (isti dan, Nace: »Keep this original version with following changes«):** krogec v vrstici za novo nalogo je poravnan s krogci nalog; »Done« je zamenjal »x« (prekliče; Enter doda); okvir »No time« je odstranjen v vseh različicah, razporejena naloga kaže »Start 9:00«; namigi in razlagalni primer so usklajeni. Preverjeno: build, 31 testov. Ni preverjeno: videz v živo. Odprto: Nace potrdi, ali se A/B/C in preklop zdaj izbrišejo.
**Kazalec nad klikljivim (isti dan, Nace: »When hovering always change pointer accordingly«):** nad vsem, kar se da klikniti, je kazalec roka. V Berna paketu nov `bernaClickPointer()` (samo macOS), vgrajen v `BernaButtonStyle`, `BernaIconButton` in `BernaRowMenu`; v Worktide dodan na kljukico naloge, črto za vstavljanje in »New task« v praznem seznamu. Onemogočen gumb obdrži puščico. Sistemski gumbi v orodni vrstici niso spremenjeni. Preverjeno: build Worktide + 31 testov, build Berna za iOS. Ni preverjeno: kazalec v živo. Kopija Berna skilla ni osvežena (`scripts/install-skill.sh`).
**Pas z orbom v svetli temi (isti dan, Nace: »Adjust banner for light theme«):** pas ni več vedno črn. V svetli temi je kartica kot ostale (`surface`), orb pa je risan temno na svetlem: iste barve z obrnjeno svetlostjo (`onLight` v shaderju, `OrbRenderer.isOnLight`, prekrivanje namesto seštevanja). Temna tema je nespremenjena. Preverjeno: build, 31 testov, shader se prevede. Ni preverjeno: videz orba na svetlem v živo (vseh 6 faz, posebej sonce).
**Pregled svetle in temne teme (isti dan, Nace: gumb »New project« je v temni temi precej bolj kontrasten kot v svetli; komponente naj se res prilagodijo temi):** izračunani kontrasti vseh parov barv. Popravki v Berna paketu (veljajo za vse Berna aplikacije): `fill` 5 % / 20 % → 8 % / 14 % (sivo polnilo je bilo v svetli komaj vidno, 1,12 : 1, v temni močno, 1,91 : 1; zdaj 1,20 in 1,55); `textTertiary` #868688 / #A0A0A5 → #6E6E73 / #8E8E93 (v svetli je bil pod 4,5 : 1, v temni skoraj enak sekundarnemu; zdaj 5,1 in 5,2). Usklajena `colors.json` in `web/index.html`. V Worktide: pas z orbom je `BernaCard` v obeh temah (v temni ni več črn na črnem); kljukica na opravljeni nalogi je v temni temi črna na svetlo modrem (bela je imela 3,2 : 1). Preverjeno: build Worktide + 31 testov, build Berna za iOS, izračun kontrastov. Ni preverjeno: videz v živo (posnetek zaslona ni dovoljen), druge Berna aplikacije z novima vrednostma.
**Pas z orbom spet črn (isti dan, Nace: »Keep banner in black because it looks a lot better on black bg«):** pas je črn v obeh temah kot prej; svetla različica pasu in temno risan orb (`onLight`, `isOnLight`) sta odstranjena. Ostali popravki tem ostanejo. Preverjeno: build, 31 testov.
**»Add task« poravnan (isti dan, Nace: gumb je videti narobe postavljen):** »Add task« je zdaj vrstica seznama: »+« stoji pod krogci nalog, napis pod imeni, hover je enak kot pri nalogi; ločnica nad njim ima 4 pt zraka zgoraj in spodaj (v vseh različicah razen B). Preverjeno: build, 31 testov. Ni preverjeno: videz v živo.
**Samo Original (isti dan, Nace: »only keep original«):** različice A, B, C in preklop v orodni vrstici so izbrisani (`AppSettings.addingStyle`, `EndTaskRow`, `InsertLine`, `InsertedTaskRow`, `EmptyListPrompt`, `NewTaskLine`); `DayStore.Adding.task` nima več `before`. `DayStore.addTask` še sprejme `before`, `start` in `duration` (pokrito s testi, v oknu neuporabljeno). Orb v pasu je 20 % večji (`controlLarge * 2.4`). Preverjeno: build, 31 testov. Ni preverjeno: videz v živo.
**Naslednji korak:** Nace pregleda obe temi v živo; nato točke 10–13 iz ONBOARDING §6. Spremembe v Berna paketu (hover gumbov, Mac velikosti seznamov, kazalec, `fill`, `textTertiary`) še niso commitane; kopijo Berna skilla osvežiti s `scripts/install-skill.sh`.

## 2026-11-10 — fokus predlogi umaknjeni, platno počiščeno

**Narejeno:** Nace: orb je bil v mirovanju komaj viden (45 % prosojnost, majhen, malo točk). Telefon vrnjen na različico pred fokus predlogi (velik svetel orb, kljukica premakne orb). Mac: orb in pas vrnjena na isto (»X of Y tasks done«, brez časovnika), postavitev 3 ostane. Izbrisani vsi artboardi »focus vs normal« (iPhone 1–4, Mac 1–4). Okno Mac je bilo na platnu izbrisano in je obnovljeno. Mac: naslov »Schedule« nad kartico kot »Tasks«. Obkljukane naloge gredo na dno seznama (Mac in telefon). ONBOARDING usklajen s platnom.
**Preverjeno:** sintaksa skript. **Ni preverjeno:** prikaz na platnu.
**Okno Mac v kodi (isti dan):** nov Xcode projekt (XcodeGen), SwiftUI okno za načrtovanje po platnu: pas z orbom, naloge po projektih (kljukica, dodajanje projekta in naloge, »No time« → prvi prost termin, vlečenje na urnik), urnik z okvirji in črto »zdaj«, puščici za dan v naslovni vrstici. Orb je Metal koda iz Still Focused, korake vodi število obkljukanih nalog. Berna paket razširjen na macOS (varnostna kopija pred spremembo; dodani `footnoteStrong`, `controlCompact`, gumb `.compact`). Razlagalni primeri namesto shranjevanja (Nace).
**Preverjeno:** Berna se prevede za iOS in macOS (preverjanje tipov), koda aplikacije se prevede (preverjanje tipov), pravila dneva in koraki orba (11 testov, zagnani z nadomestnim zaganjalnikom), izris okna v svetli in temni temi primerjan s platnom. Pozneje isti dan (z Nacetovim dovoljenjem zunaj peskovnika): `xcodegen generate`, pravi build v Xcode in 11 testov (Swift Testing) uspešni; Berna je v gitu in na GitHubu (`nacebertoncelj-oss/Berna-design-system-`, 2 commita: pred in po spremembah za Mac). **Ni preverjeno:** orb v živo, vlečenje, tipkovnica (posnetek zaslona ni dovoljen).
**Odstopanja od platna:** Open Sans namesto SF; kartice z radijem 24 (BernaCard) namesto 16; dan in puščici v pravi naslovni vrstici okna; brez gumba za nastavitve; »Start focus on iPhone« onemogočen.
**Polish okna Mac (isti dan, Nace: »free hands«, v mejah Berna):** hover na vrsticah nalog, okvirjih urnika, kljukici (predogled kljukice) in »No time« (accent); Berna gumbi imajo hover (sprememba v paketu). Animacije z `BernaMotion`: obkljukana naloga zdrsne na dno, števci se zavrtijo, okvir v urniku se pojavi (`pop`), menjava dneva zbledi, polja za dodajanje zbledijo. Vlečenje: predogled, kam bo naloga padla (črtkan okvir z uro, na pol ure, naloga je centrirana na kazalec); tudi okvirje v urniku se da vleči. Desni klik na nalogo: opravljeno, dodaj/odstrani iz urnika, izbriši. ⌘← / ⌘→ dan, ⌘T danes. Namig v praznem urniku. Reduce Motion: vse spremembe brez gibanja.
**Ročaj med stolpcema (isti dan, Nace):** viden samo pod kazalcem, vlečenje spremeni širino nalog/urnika, privzeto in ob dvojnem kliku polovica; blizu sredine se prime nanjo; lastna širina se shrani (`tasksColumnCustomWidth`, 0 = polovica).
**Ročaja na okvirju v urniku (isti dan, Nace):** zgornji rob spremeni začetek, spodnji konec (po pol ure, znotraj dneva, najmanj pol ure); pravila v `DayPlan.movingStart/movingEnd`.
**Urejanje imena naloge (isti dan, Nace):** dvojni klik v seznamu ali »Rename« v meniju. UX pregled: seznam manjkajočega po pomembnosti je v ONBOARDING §6; gremo po vrsti.
**Preverjeno:** build v Xcode, 13 testov, statičen izris postavitve. **Ni preverjeno:** hover, animacije in vlečenje v živo.
**Naslednji korak:** Nace preizkusi okno (orb, hover, vlečenje, desni klik); nato nastavitve (⌘,) ali shranjevanje. Sprememba hoverja v Berna paketu še ni commitana. Berna skill kopijo osvežiti s `scripts/install-skill.sh`.

## 2026-11-09 (2) — fokus vs navaden način: 4 predlogi

**Narejeno:** Mac: samo postavitev 3 (pas na vrhu); postavitve 1, 2, 4 odstranjene. Nace je izbrisal telefon s časovnimi bloki. Telefon na novo: navaden način (naloge samo za branje) in fokus (urejanje nalog: kljukica, tap na ime = preimenuj, prazno ime = izbriši, »Add task«). Orb v fokusu napreduje po času (Tweak `orbStep`: 1 min / 30 s / 5 s za predogled), zunaj fokusa miruje. Štirje predlogi razlike (Tweak `focusStyle`, na platnu iPhone + Mac za vsakega): 1 orb se zbudi (majhen in zatemnjen → velik), 2 luči ugasnejo (svetel zaslon → črn), 3 svetleč okvir + časovnik, 4 velika trenutna naloga zunaj fokusa → orb v fokusu. Prehodi 0,8 s.
**Preverjeno:** sintaksa skript. **Ni preverjeno:** prikaz in animacije na platnu.
**Odstopanja:** obroč okoli orba (Tweak `ring`) in časovni bloki na telefonu odstranjeni; obkljukane naloge ne premikajo več orba (predpostavka).
**Naslednji korak:** Nace izbere predlog 1–4; potrdi, da kljukice ne premikajo orba.

## 2026-11-09 — nerazporejene naloge na Macu: tri možnosti

**Narejeno:** Nace: razlika med razporejenimi in nerazporejenimi nalogami v seznamu na Macu je prevelika; želi enoten videz in tih znak, da naloga še ni v urniku. Na platnu nova vrsta »Mac — not scheduled yet: options« z možnostmi A (prazen časovni okvir »No time« s črtkano obrobo), B (skupina »Not scheduled« na dnu projekta), C (stolpec ure levo, »–« za nerazporejene). V vseh treh so vse vrstice enake, razporejene naloge niso več sive. Izbira je tudi v Tweaks okna Mac (`unscheduledLook`, privzeto »Current«).
**Preverjeno:** sintaksa skripte. **Ni preverjeno:** prikaz na platnu.
**Odločitev (isti dan):** Nace je izbral A. A je zdaj edini videz okna Mac (in Mac temni); možnosti B, C, stari videz, Tweak in vrsta z možnostmi so odstranjeni.
**Hierarhija (isti dan):** cilji na Macu – naslov krepko, projekt 11 px siv; enako za opise v nastavitvah.
**Cilji pod naloge (isti dan):** Nace: naloge so glavne, cilji le za tiste, ki želijo prioritizirati. Na Macu so cilji zdaj pod nalogami (A, privzeto). Na platnu vrsta »Mac — where goals live: options«: A pod nalogami, B zvezdica na nalogi (do 3, brez ločenega razdelka), C tiho v stranski vrstici nad orbom. Tweak `goalsPlacement`. Ni preverjeno na platnu.
**Brez navigacije (isti dan):** Nace in Claude: navigacija (Today, Upcoming, Projects, Goals) ni potrebna – app je en dan, dneve menjajo puščice v glavi. Odstranjena v vseh postavitvah. Na platnu vrsta »Mac — layout without navigation: options«: 1 orb levo (privzeto), 2 orb desno, 3 pas z orbom na vrhu, 4 majhen orb v orodni vrstici. Tweak `layout`. Ni preverjeno na platnu.
**Cilji odstranjeni (isti dan):** Nace: »Remove goals completely«, »ne želim zakomplicirati«. Odstranjeni na Macu, telefonu (postavitev c) in v menijski vrstici; vrsta z možnostmi ciljev izbrisana.
**Naslednji korak:** Nace izbere postavitev 1–4; nato urnik na telefonu na okvirje po nalogah; popover v menijski vrstici uskladiti s projekti. Platno je bilo 2026-11-03 posodobljeno (iPhone časovni bloki, Mac temni, nastavitve) brez vpisa v dnevnik.

## 2026-11-02 — prvi zasloni v Claude Design

**Narejeno:** Design platno »Worktide«: iPhone (a) časovnica in (c) cilji + časovnica (preklop postavitve in orba v Tweaks, obkljukanje nalog premika orb), Mac okno za načrtovanje, popover v menijski vrstici. Orb je prava animacija iz `Still_Focused/Animation reference/orb-stages-reference.js`, prirejena na korake po nalogah (`project/orb.js` na platnu).
**Preverjeno:** orb.js v brskalniku (vseh 6 faz, koraki 1→2, 5→prehod→sonce, sonce→1, nazaj). **Ni preverjeno:** zasloni na platnu.
**Predlogi (ne odločeno):** temni telefon, svetel Mac, modri accent #2756D9 / #5B8CFF, macOS velikosti pisave (13 pt body) – treba dodati v Berna.
**Popravki istega dne:** Mac – naloge po projektih, vsaka naloga svoj okvir v urniku, dodajanje projekta/naloge v seznamu; telefon – odstranjena glava in prikaz z malim orbom.
**Naslednji korak:** urnik na telefonu prestaviti na okvirje po nalogah (še vedno bloki); popover v menijski vrstici uskladiti s projekti.

## 2026-11-02 — ime in prve odločitve

**Narejeno:** izbrano ime Worktide; odločitve za v1 zapisane v ONBOARDING §2.
**Preverjeno:** – (samo dokumentacija). **Ni preverjeno:** blagovna znamka, domene .io/.co.
**Naslednji korak:** oblikovanje zaslonov v Claude Design.
