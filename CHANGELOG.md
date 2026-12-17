# Changelog

Versions follow `YYYY.MM.N` (year, month, release within that month). The current version is in `VERSION`.

## Unreleased

### Bar gebruikt geen CPU meer als er niets beweegt
- Quickshell en Hyprland zaten elk rond 60% CPU. Oorzaak: het oude volumepaneel werd op elk scherm altijd geladen, ook dicht, en had eindeloze animaties (pulserende ring, draaiende achtergrond, golf). Zolang er één animatie loopt tekent Qt elk frame alle vensters van de bar opnieuw, en moet Hyprland elk frame alles opnieuw samenstellen. Het paneel laadt nu alleen als het open is.

### Werkvlak springt niet meer terug na openen
- Een vak omhoog of opzij scrollen en dan iets openen via de launcher liet de camera terugspringen naar het oude, gevulde vak, en het nieuwe venster landde daar ook. Oorzaak: bij het sluiten van de launcher geeft Hyprland de focus terug aan het vorige venster, en het werkvlak volgde die focus. Focus die zo terugkomt (of terugkomt bij hetzelfde venster) verschuift de camera nu niet meer.
- De uitzonderingen voor werkruimte wisselen, scratchpad dicht en zwevend venster dicht werkten nooit: Hyprland geeft de reden als bitvlag door (2048, 4096, 16384), niet als 11/12/14. Rechtgezet.

### Modules ronde 2: statusstrook, Super+Tab, Sfeer, wallpaperkiezer en slot
- Nieuwe modules onder Instellingen › Modules, met een nieuwe groep **Schermvullend**:
  - **Statusstrook**: aan/uit, rand (bij stijl, boven, onder) en hoogte (bij stijl, laag, normaal, hoog).
  - **Overzicht (Super+Tab)**: aan/uit, grootte, rijen, vensters (live, rustig, uit), achtergrond dimmen, lege rijen en speciale werkruimtes. Geldt bij de volgende keer openen.
  - **Sfeer (Super+A)**: welke van de drie rijen hij toont; pijltjes en 1–3 slaan verborgen rijen over.
  - **Wallpaperkiezer**: alle vaste keuzes en bronnen, verhuisd van Bureaublad.
  - **Vergrendelscherm**: muziek, volgende afspraak en meldingen op het slot apart aan of uit. Het slot zelf kan niet uit.
- Zoeken in Instellingen en de launcher (`/`) springt nu meteen naar de juiste module.


### Bureaubladspeler tekent niet meer onder vensters
- De cassette, discman en draaitafel op het bureaublad draaiden elk frame door op alle schermen, ook als er vensters overheen lagen (bar ~100% CPU met muziek aan). Staan er vensters op de werkruimte van dat scherm, dan staat de animatie nu stil; zonder vensters draait hij gewoon.

### Wallpaperwissel: rustige fade en vloeiender op drie schermen
- De overgang tekent de drie schermen na elkaar in één draad; elk scherm wachtte daarbij op zijn eigen vsync, waardoor de animatie schokte. De gepatchte skwd-paper wacht nu niet meer per scherm (de frame-callbacks bepalen het tempo).
- Nieuwe overgang `kingstra-fade`: een gewone crossfade van 0,7 s in plaats van een willekeurig druk effect. Wordt alleen gezet als er nog niets gekozen was (of "random").
- Bouwen hergebruikt de vorige cargo-build: een patchwijziging kost nu minuten in plaats van ~15 min.

### Updater: wallpaper-renderer bouwen is zichtbaar
- Moet de gepatchte wallpaper-renderer (eenmalig) gebouwd worden, dan zegt de updater dat erbij met de verwachte duur, in plaats van stil op "patchen" te blijven staan.
- skwd-daemon herstart alleen nog als de renderer echt veranderde; anders flitst de wallpaper niet meer bij elke update.

### Foutmeldingen in het shell-log opgeruimd
- Draaitafel, walkman en discman gaven bij elke opbouw "Unable to assign [undefined]": kleine onderdelen lazen de maat van hun ouder voordat die er was. Ze lezen nu een vaste maat.
- Een actieknop in een melding gaf "card is not defined" als de app de melding al opruimde. De melding schuift nu eerst weg en voert dan de actie uit. Hetzelfde voor klikken op de melding zelf en voor een snel antwoord ("leave is not a function").

### Modules: elk onderdeel van de shell met een eigen pagina
- Instellingen › **Modules** werkt nu zoals bij Cykler: een lijst per groep (Balk en panelen, Bureaublad) met per module of hij aan staat. Een rij opent de pagina van die module: bovenaan **Aan**, daaronder zijn eigen instellingen.
- Twaalf modules: Zijbalk, Launcher (welke groepen hij toont), Eiland (volume, meldingen, muziek, bevestigingen apart), Meldingen-popups (met niet storen), Controlecentrum, Dock, Spiekbriefje bij Super (hoe lang vasthouden), Klok en muziek (plek van de klok, mediakaart), Speler (welke speler, screensaver), Lichtvlek, Zoomknop, Vensterkaders (Neon).
- Zijbalk en speler staan niet meer op Bureaublad maar onder Modules; Bureaublad heeft knoppen ernaartoe. `kingstra settings modules/eiland` opent meteen een module, `kingstra module <naam> aan|uit` zet er een aan of uit.
- Alles staat standaard zoals het was. Keuzes in `~/.local/state/kingstra/modules.json`; de lijst zelf in `config/quickshell/ShellModules.qml` (nieuwe module = één regel plus een pagina in `settings/modules/`).

### Zwevende vensters liggen op het werkblad
- Een zwevend venster staat niet meer vast op het scherm: scroll je het werkvlak (toetsen, Super+middelmuis, touchpad), dan schuift het precies even ver mee, net als de tegels.
- Vastgepinde en schermvullende vensters, de werkvlakkaart en de shell zelf blijven staan.
- Noodrem: `"float_follow": false` in `~/.config/kingstra/werkvlak.json` zet het uit.

### Waaier in de wallpaperkiezer vult het hele scherm
- In de weergave **Waaier** liggen de kaarten nu over het hele scherm, met de punt aan de rechterrand. Kop, zoekbalk en knoppen zweven erboven op een zachte schaduw. De andere weergaven blijven in hun vak.
- De gekozen eigen foto laadt na een korte pauze het origineel op schermmaat, dus geen wazige thumbnail meer op groot formaat.
- Bewegende videokaarten zijn nu 960x540 in plaats van 480x270. Oude loopjes worden vanzelf opnieuw gemaakt zodra je ze ziet.

### Schermopname werkt weer, ook op het staande scherm
- Een gebied dat over twee schermen liep, liet wf-recorder meteen stoppen terwijl je wel "Opname loopt" zag, en er kwam geen bestand. Het gebied wordt nu bijgesneden tot het scherm waar je begon te slepen (melding zegt welk scherm).
- **Heel scherm** op het staande scherm rekende breedte en hoogte verkeerd om; opnemen gaat nu per scherm met `-o`.
- Opnames van een gedraaid scherm kwamen gekanteld uit (Hyprland levert ze al rechtop, wf-recorder draaide nog eens). Dat dubbele draaien staat nu uit.
- Lukt de start niet, dan zie je "Opnemen mislukt" met de reden; foutuitvoer staat in `~/.cache/kingstra/wf-recorder.log`.

### Launcher zoekt alles door elkaar, met kopjes
- Gewoon typen in de launcher (Super+Ctrl+Enter) toont apps, acties, open vensters, instellingen en een som nu in groepen met een klein kopje (Rekenen, Apps, Acties, Open vensters, Instellingen, Meer apps). Bij een leeg veld: Recent en Apps; bij F1: Voorvoegsels en Snelle acties. Een kopje verschijnt alleen als er meer dan één groep is.
- De letters die je typte lichten op in de namen, in de accentkleur (ook bij `@` vensters en `/` instellingen).
- Voorvoegsels, sneltoetsen, vastzetten en de afgeronde rijen met hun kleurovergang blijven zoals ze waren.

### Stijl in woorden: kiezen, willekeurig, bewaren en weggooien
- **Instellingen › Uiterlijk** heeft nu zes keuzes zonder getallen: Hoeken (hoekig, zacht, gemiddeld, rond), Ruimte (krap, normaal, ruim), Effecten (uit, rustig, normaal, uitbundig: blur, schaduw, glas en gloed samen), Kleur uit je wallpaper, Licht of donker, Lettertype. Daaronder **Willekeurig** en **Bewaar als stijl** (met een naam, of leeg voor "Mijn stijl 1").
- **Sfeer (Super+A)**, eerste rij heet nu **Stijl**: je bewaarde stijlen naast de zes thema's, plus Willekeurig en Aanpassen…. Een kruisje bij hover (of Delete) gooit een stijl weg; het eiland biedt Ongedaan maken. Ingebouwde thema's worden dan alleen verborgen.
- Een stijl = basisthema (de balk) + jouw keuzes. Bewaard in `~/.local/state/kingstra/stijlen/`; de keuzes gaan zoals voorheen in `theme-overrides/`, het thema-bestand blijft heel. Nieuw commando `kingstra stijl` (lijst, stand, zet, willekeurig, bewaar, laad, weg, herstel, terug).

### Klok in de kalender: seconden knipperen niet meer
- De seconden naast de grote klok in de kalender sprongen elke tik even fel en daarna gedimd. Ze staan nu rustig op vaste helderheid; de rest van de kalender en zijn animaties blijven gelijk.

### Wallpaperwissel zonder heen-en-weer flikkeren
- De patch maakte de wissel trager (~1 s, scherm voor scherm) dan de overgangsanimatie duurt (~750 ms), waardoor na de animatie kort het oude beeld terugkwam. skwd-paper-still vult nu één buffer per schermmaat (DP-1 en DP-3 delen er één), parallel en zonder de bron per scherm te kopiëren, en wisselt alle schermen in één keer.
- De overgangsanimatie (skwd-paper) had upstream dezelfde fout en liep op een staand scherm samengeperst. De patch snijdt de overgang nu per scherm op de GPU bij vanuit het bronbeeld op volle resolutie. `kingstra-build-paper-still` bouwt skwd-paper mee als `clang` (libclang voor de ffmpeg-bindings) aanwezig is en koppelt hem via `SKWD_PAPER_BIN`.

### Wallpaper niet meer samengeperst op een staand scherm
- skwd-paper-still (skwd-daemon r93) maakte één beeldbuffer voor het eerste scherm en rekte die op elk ander scherm op. Een staand scherm kreeg zo het hele liggende beeld horizontaal samengeperst. `config/skwd/paper-still/kingstra.patch` geeft elk scherm een eigen buffer op zijn echte pixelmaat (bij 90/270 graden gedraaid), zodat `fill` per scherm bijsnijdt.
- `kingstra-build-paper-still` bouwt de gepatchte binary (alleen voor de gepinde skwd-daemon-versie), zet hem in `~/.local/share/kingstra/` en wijst skwd-daemon erheen met `SKWD_PAPER_STILL_BIN` in een systemd-drop-in. Met `--apply` herstart het skwd-daemon en zet de huidige wallpaper opnieuw. Fase 09 van de installer draait het. Bij een nieuwere skwd-daemon verdwijnt de drop-in en geldt weer upstream.

### Wallpaperkiezer: bewegende videokaarten en Waaier
- **Videokaarten bewegen.** De gekozen video en zijn directe buren spelen in de kiezer een klein stil loopje af (in hexagons alleen de rij van je keuze); met de muis erboven speelt een videokaart ook. Het loopje vloeit over het stilstaande frame in dezelfde vorm (afgeronde hoeken, hexagon, boog). Bij snel scrollen start er niets: pas na een korte rustpauze.
- Loopjes worden één keer gemaakt (`backend.py clip`: 480×270, 24 fps, geen geluid, max. 40 s, lage prioriteit) in `~/.cache/kingstra/wallpaper-picker/clips` en verdwijnen vanzelf als de video weg is. Uit te zetten in Instellingen › Bureaublad › Wallpapers › Bewegende videokaarten.
- **Nieuwe weergave Waaier**: schermvullende taartpunten met de punt in één draaipunt aan de rechterrand (rond knopje met het nummer). De gekozen wallpaper is een brede punt, de rest smalle repen erboven en eronder; het beeld blijft rechtop. Bij openen schieten de repen vanuit het punt naar links binnen en vouwen open; scrollen draait alles rond het punt. Te kiezen in de kiezer en bij Weergave bij openen. Idee voor beide uit skwd-wall v2, zelf gebouwd.

### Super+Ctrl+scrollen (werkvlakzoom) weer terug na bibliotheekupdate
- Op 26 nov kreeg hyprgraphics een nieuwe soname (.so.5 -> .so.6) en herbouwde Arch Hyprland met dezelfde commit-hash. De zoom-plugin was tegen .so.5 gebouwd, laadde stil niet meer, en dan maakt `binds.lua` de Super+Ctrl+wiel-toetsen niet aan. `kingstra-build-native-zoom` neemt nu de versies van aquamarine, hyprutils, hyprgraphics, hyprlang en hyprcursor op in de bouwsleutel en bouwt opnieuw als een bestaande build een bibliotheek mist (`ldd` "not found").

### Schaal (zoom) per scherm, voor een groot presentatiebord
- **Beeldschermen** (tegel in Snelle instellingen) heeft een rij **Schaal**: 100% tot 300% voor het gekozen scherm. Groter maakt alles op dat scherm groter (tekst, vensters, balk), zodat een groot bord of een tv leesbaar wordt. De knoppen kiezen altijd een schaal die Hyprland zonder afronden accepteert (op een 1080p-scherm wordt 175% dan 167%). Wordt per aansluiting onthouden in `monitors-local.lua`.
- **Sneltoetsen** voor tijdens een presentatie: Super+Ctrl+= groter, Super+Ctrl+- kleiner, Super+Ctrl+0 terug naar 100%, voor het scherm met de focus. Schermen rechts van of onder dat scherm schuiven mee, zodat er geen gat ontstaat. `config/hypr/scripts/display-scale.sh`.
- **Toepassen in Beeldschermen bewaart nu kanteling en spiegelen.** Eerder schreef Toepassen alleen resolutie, positie en schaal weg, waardoor een staand (gekanteld) scherm weer liggend werd. Ook de schermkaartjes rekenen met de staande maat.

### Nalooprond ongeteste functies (16 nov)
- **Helderheid stuurde op de pc het scroll-lock-lampje aan.** Zonder schermverlichting pakte `brightnessctl` het eerste apparaat dat het vond (een toetsenbord-led). Alle plekken (energiepaneel, Snelle instellingen, OSD-toetsen, Schermen, idle-dimmen) vragen nu alleen nog `-c backlight`; zonder verlichting verdwijnt de schuif in plaats van 0% te tonen.
- **Energiepaneel toonde volume 0% en gedempt**: het paneel volgde de Pipewire-uitgang niet zelf (`PwObjectTracker`), dus de waarden bleven leeg als niets anders in het proces hem volgde.
- **Instellingen: Invoer, Sessie, Geluid, Netwerk, Updates, Back-up, Ruimte en Schermen** bonden hun breedte aan iets wat in een ScrollView niet bestaat; de Invoer-kaart werd daardoor een smalle kolom met tekst buiten de rand. Ze vullen nu de pagina.
- **Live dicteren** typt geen whisper-verzinsels als "TV GELDERLAND 2021" of Amara-aftiteling meer bij ruis.

### Cursor en Claude Code in thema
- Cursor krijgt nu hetzelfde gegenereerde Kingstra-kleurthema als VS Code (extensie via de echte CLI in de AppImage, niet de `cursor`-wrapper die de hele app start). Omdat Cursor `window.autoDetectColorScheme` aan heeft, zet de sync ook `workbench.preferredDark/LightColorTheme`.
- Claude Code in de terminal krijgt een eigen thema `~/.claude/themes/kingstra.json` uit het matugen-palet (accent, randen, achtergronden van berichten), licht of donker volgens het thema. De sync kiest `custom:kingstra` eenmalig in `~/.claude/settings.json`; een eigen keuze daarna blijft staan. Claude Code laadt wijzigingen live.
- Claude Desktop heeft geen thema-aansluiting; het volgt alleen licht/donker van het systeem als de app op "Systeem" staat.

### Fastfetch nieuw
- **Nieuwe indeling** voor het overzicht bij het openen van een terminal: een Kingstra-kroon in plaats van het grote Arch-logo, en de gegevens in drie groepen (systeem, bureaublad, hardware) met een boomlijn. Nieuw erbij: het actieve Kingstra-thema en de schermresolutie. Geheugen en schijf hebben een balkje.
- **Kleuren volgen het thema**: alleen de terminalkleuren die matugen voor kitty maakt (accent 1 voor de namen, accent 3 voor de kopjes, outline voor de lijnen).
- **Geen afgebroken regels meer**: Lettertype toont alleen het terminallettertype, GPU alleen de kaartnaam, en te lange regels worden afgekapt in plaats van afgebroken, zodat het logo niet meer verschuift.

### Printen: passend op A4
- **"Passend op pagina" weer te kiezen.** GTK4 (4.24) gebruikt ook buiten Flatpak de print-portal. Die dialoog laat de eigen tabbladen van apps weg, zoals "Page Handling" in Papers, en dan blijft de schaal op "geen": een grote PDF of foto kwam op 100% half van het A4 af. De installer zet nu `org.freedesktop.impl.portal.Print=none` in `portals.conf`, zodat GTK-apps hun eigen printdialoog met "Fit to Printable Area" tonen.
- **A4 standaard in plaats van US Letter.** Met de en_US-locale kozen printdialogen Letter. De installer genereert `nl_NL.UTF-8` en zet `LC_PAPER` via `~/.config/kingstra/paper-locale` (Hyprland-env en dbus/systemd). Na opnieuw inloggen is A4 de standaard. Papers/Evince-instellingen die nog op Letter stonden, gaan eenmalig naar A4.

### Startscherm na het inloggen, vloeiend afsluiten
- **Startscherm**: na het inloggen dekt hetzelfde Kingstra-beeld als het opstartbeeld (vervaagde achtergrond, bol, ringen) alle schermen af tot de balk en de achtergrond er zijn. Daarna vervaagt het in één keer, zodat je de onderdelen niet meer één voor één ziet verschijnen. Het beeld staat hooguit 12 s, met een harde limiet van 15 s, en klikken gaan erdoorheen. `config/quickshell/splash/Splash.qml`, gestart als eerste stap van `kingstra-session-start`. Uitzetten kan met `touch ~/.config/kingstra/geen-startscherm`.
- **Balk ~2 s eerder**: wallpaper-init (dat zelf 1,2 s op skwd wacht) draait nu op de achtergrond en houdt de balk niet meer op.
- **Afsluiten/herstarten vanuit de shell** (aan/uit-menu en batterijpaneel) gaat via `kingstra-power`: eerst vaagt het Kingstra-beeld over alle schermen in, daarna neemt het afsluitbeeld van Plymouth het over.

### Opstart- en afsluitbeeld zichtbaar
- **Opstartbeeld op alle schermen (NVIDIA):** `sudo /usr/local/lib/kingstra/kingstra-opstart-nvidia` (of uit de repo `config/system/vangnet/`) zet de NVIDIA-driver en Plymouth in de initramfs van alleen de gewone kernel (`/etc/mkinitcpio-kingstra.conf` via `linux.preset`). linux-lts ("Kingstra (veilig)", "Kingstra herstel") en de fallback-images blijven ongemoeid als terugval. Het script controleert de ruimte op /boot, maakt een back-up en draait zichzelf terug als mkinitcpio faalt of de image nvidia-drm/plymouth mist. Een pacman-hook bouwt de initramfs opnieuw na een NVIDIA-driverupdate. `--undo` zet alles terug, `--status` laat de stand zien. Met NVIDIA vroeg krijgt het linux-item geen `plymouth.use-simpledrm` meer. De installer zet het niet zelf aan.
- **Schermen op het inlogscherm in de verkeerde volgorde (oorzaak gevonden).** `xorg-xrandr` was niet geïnstalleerd, dus `kingstra-sddm-xsetup` kon de schermindeling niet zetten en X hield de NVIDIA-standaardvolgorde aan (muis liep niet logisch van scherm naar scherm). De fout ging alleen naar stderr, en SDDM gooit die weg. Nu: `xorg-xrandr` in de installer en het manifest, het script logt naar de journal (`journalctl -t kingstra-sddm-xsetup`) en schrijft een momentopname naar `/run/kingstra-sddm-xsetup.txt`, en toetsenbordindeling en schermen falen los van elkaar (de toetsenbordindeling viel eerder mee weg).
- **Opstartbeeld kwam niet in beeld.** Plymouth slaat het firmwarebeeld (simpledrm) standaard over en wacht op de echte driver. Op de pc met de NVIDIA-kaart is die pas op 6,7 s klaar, en op 7,5 s neemt het inlogscherm al over: het Kingstra-beeld stond hooguit een fractie van een seconde. De Kingstra-opstartitems krijgen nu `plymouth.use-simpledrm`, zodat Plymouth meteen tekent (vanaf ~4,4 s) en daarna overschuift naar de NVIDIA-driver. Initramfs en mkinitcpio blijven ongemoeid; "Kingstra herstel" en de oorspronkelijke Arch-items blijven zonder opstartbeeld als terugval.
- **Afsluitbeeld soms wel, soms niet.** Plymouth startte bij elke afsluiting, maar vaak terwijl Hyprland nog aan het afsluiten was en het scherm vasthield (een keer crashte Hyprland zelfs tijdens het afsluiten). Dan kreeg Plymouth geen beeld. Nieuwe drop-in voor `plymouth-poweroff/-reboot/-halt`: eerst wachten tot Hyprland en X weg zijn (hooguit 6 s), dan pas het afsluitbeeld.

### Wallpaperkiezer opgeschoond, MoeWalls erbij, video's op schermmaat
- **MoeWalls** is een nieuwe videobron in de kiezer: zoeken, Vergroten speelt het voorbeeldfilmpje van de site, Opslaan haalt de echte video op. De kiezer stelt zich eerlijk voor (geen nagemaakte browser) en downloadt alleen als jij op Opslaan drukt. Voor persoonlijk gebruik; de rechten blijven bij de makers. AI-werk is herkenbaar aan de tags van de site, dus **Geen AI** werkt ook hier.
- **Video's op schermmaat**: een opgeslagen video wordt omgezet naar de maat uit Instellingen › Bureaublad › Wallpapers (standaard je hoogste scherm, 30 beelden per seconde, h264). Alleen wat groter, sneller of zwaarder is wordt omgezet; het origineel gaat naar de prullenbak. De mapbewaker doet hetzelfde voor video's die je zelf in `~/Pictures/Wallpapers` zet. Elke video speelt op elk scherm apart, dus dit scheelt drie keer rekenwerk.
- **Instellingen › Bureaublad › Wallpapers** (nieuw): weergave bij openen, sorteren, Sfeer, Geen AI, videomaat en -beelden per seconde, hexagonrijen en welke bronnen als tab verschijnen. De Sfeer-knop is uit de kiezer naar hier verhuisd; weergave, sorteren en filters wissel je nog steeds in de kiezer zelf.
- Standaard verborgen bronnen (aan te zetten in Instellingen): GoodFon (weinig resultaten), HDQwalls (alleen een link), Pixabay foto's (max. 1280 px met een gewone sleutel), WallpapersCraft, WallpapersWide en Wallpapers.com (grotendeels hetzelfde aanbod als Alpha Coders). Pixabay video blijft.
- **Pexels** en Pexels video zijn verwijderd: Pexels geeft geen nieuwe sleutels meer uit. Eerder opgeslagen bestanden houden hun gegevens.
- **Achtergrond weg na een herstart (opgelost):** stond er een videowallpaper aan, dan kreeg skwd na een herstart het mp4-bestand als foto. Zijn beeldverwerking (magick) liep dan tot 12 GB op en werd steeds gestopt, waardoor de achtergrond leeg bleef. `last-wallpaper` bevat bij een video nu het stilstaande frame (de video zelf staat in `last-video-wallpaper`), en apply-shell-state, kingstra-theme-switch, kingstra-matugen-run, matugen-apply.sh en wallpaper-init.sh zetten een videopad altijd om naar dat frame.
- **Videowallpaper speelde niet na opstarten:** de sessie startte zonder `~/.local/bin` in PATH, waardoor wallpaper-init `kingstra-wallpaper` niet vond en alleen het stilstaande frame via skwd zette. kingstra-session-start en wallpaper-init zetten `~/.local/bin` nu zelf in PATH; de terugval meldt zich in het sessielog.
- **Halve kiezer leeg:** de cache-opruiming telde de thumbnails van je eigen collectie mee in hetzelfde budget als online zoekresultaten en voorbeelden, en gooide bij elke opening de oudste ~170 weg. Eigen thumbnails vallen nu buiten het budget en verdwijnen alleen als het bestand weg of veranderd is; online cache begrensd op 384 MiB.
- **Kiezer op kleur vloeiender:** sorteren op de doorlopende tint (graden) in plaats van 12 emmers; grijze beelden vormen van licht naar donker de brug tussen roze en rood, dus de lus sluit zonder sprong. De laatste kolom van de raat vult aan met het begin van de lijst, zodat er bij de naad geen lege plekken meer zijn.
- Omzetten en downloaden gebeurt nu buiten de wallpapermap (`~/.cache/kingstra/video-normalize`, `…/wallpaper-picker/incoming`), zodat skwd geen halve bestanden ziet en er na een onderbreking geen `.norm-*`-resten achterblijven.
- Een gedownloade video wordt in de cache omgezet en pas daarna in `video/` gezet; eerder zag de mapbewaker de ruwe download en zette hij hem tegelijk nog een keer om (dubbele CPU).
- Tijdens downloaden en omzetten blijft de kiezer bruikbaar: je kunt andere online wallpapers bekijken; alleen een tweede Opslaan/Instellen wacht. Het omzetten draait met lage prioriteit op de helft van de kernen (preset "faster"), zodat het bureaublad soepel blijft.
- MoeWalls-voorbeelden zijn AV1 of VP9; de kiezer kon AV1 niet afspelen op kaarten zonder AV1-hardware. Zo'n voorbeeld wordt nu eenmalig een kleine h264-clip (±2 s).
- mpvpaper schrijft geen statusregel per frame meer in `~/.cache/kingstra/mpvpaper.log`, en het log wordt boven 1 MB ingekort.

### Koppeling: muis delen werkt weer na een herstart van de andere machine
- Na een herstart kon de laptop een ander IP-adres gebruiken dan in de koppeling stond (bv. twee DHCP-clients: NetworkManager én systemd-networkd, dus twee adressen). lan-mouse antwoordde dan vanaf het andere adres en muis delen naar die machine lukte niet meer.
- `kingstra-lan-mouse` vraagt nu bij het starten via ssh aan de andere machine welk adres hij richting deze machine gebruikt en werkt `koppeling.json` en de lan-mouse-config bij. Niet bereikbaar via ssh: het opgeslagen adres blijft staan.
- Nieuwe lichte timer (`kingstra-koppel-ip.timer`, elke 2 min): alleen als de handshake de laatste minuten mislukte, controleert hij het adres opnieuw en herstart hij lan-mouse als het veranderd is.
- De installer schakelt systemd-networkd (en de socket/wait-online) uit als NetworkManager ook aan staat, zodat er één DHCP-client overblijft. Alleen in die combinatie.
- Nieuwe waakhond (`kingstra-koppel-waakhond.service`, op beide machines): valt de verbinding weg terwijl de muis aan de andere kant is, dan haalt hij hem terug (client uit; laat lan-mouse de capture niet binnen 2 s los, dan herstart hij lan-mouse). Is de andere machine onbereikbaar of draait lan-mouse daar niet, dan gaat de rand uit, zodat de muis niet meer naar een machine kan die uit staat; zodra hij terug is (ssh-check elke 12 s, alleen zolang de rand uit is) gaat de rand vanzelf weer aan. Met rand aan één ping per 12 s en elke minuut één ssh-check (ook als de machine aan staat maar lan-mouse daar gestopt is).
- Muis naar een slapende of net ontwaakte laptop bleef weg: de verbinding kwam tot stand maar de laptop bevestigde de muis nooit, en Ctrl+Shift+Super+Alt kwam niet meer binnen. De waakhond haalt de muis nu terug als de andere kant niet binnen 3 s bevestigt, en herstart lan-mouse bij terughalen altijd (alleen dat laat een vastgelopen capture betrouwbaar los). Daarna blijft de rand 30 s dicht en gaat pas weer open als lan-mouse aan de andere kant draait. Bij het starten zet de waakhond de rand expliciet aan (lan-mouse vergat na een `cli deactivate` zijn `activate_on_startup`).
- Een veranderd adres wordt nu live doorgegeven met `lan-mouse cli set-ips` in plaats van lan-mouse te herstarten.
- De smoke-test van de koppeling schreef via `XDG_CACHE_HOME` in je echte klembordmap; hij blijft nu in zijn eigen tijdelijke map.

### Video-wallpapers in de picker
- Video's in je collectie (mp4, webm, mkv, mov, ook in `~/Pictures/Wallpapers/video`) krijgen een rond ▶-teken op de kaart. Nieuwe keuze naast de sortering: "Foto’s en video’s", "Alleen foto’s" of "Alleen video’s".
- **Spatie** op een eigen wallpaper opent hem groot; een video speelt dan geluidloos af (klik = pauze). Enter zet hem in.
- Nieuwe bronnen **Pixabay video** (met je Pixabay-sleutel) en **Pexels video** (alleen als je een Pexels-sleutel hebt), met eigen onderwerpen (oceaan, regen, wolken, stad bij nacht…). Voorbeeld = kleine versie; opslaan haalt de versie tot 2560 px breed (geen 4K-bestanden van honderden MB) naar `~/Pictures/Wallpapers/video`.
- Een video instellen start mpvpaper op elk scherm (geluid uit, herhalen, pauzeert als hij helemaal bedekt is). De themakleuren komen nu uit een beeld van de video in plaats van je vorige foto, en dat beeld staat ook op het vergrendelscherm. Na een herstart komt de video terug.
- Clips die geen echte loop zijn (eind springt terug naar begin) krijgen bij het instellen eenmalig een versie waarin het eind in het begin overvloeit (`~/.cache/kingstra/video-loops`, origineel blijft). Echte loops worden herkend en niet aangeraakt. Uitzetten: `KINGSTRA_VIDEO_SMOOTH_LOOP=0`.
- Eigen foto's en video's kunnen naar de prullenbak: prullenbakje bij hover, in het grote voorbeeld of met Delete, twee keer klikken. Een actieve video mag ook weg (de vorige foto komt terug).
- mpvpaper startte eerder met opties die het niet kent en hield de picker vast; dat is opgelost. De installer installeert mpvpaper standaard.

### Koppeling: gekopieerde bestanden plakken op de andere machine
- Bestanden of mappen die je in Bestanden kopieert (Ctrl+C) gaan nu zelf mee naar de gekoppelde machine en staan daar klaar om met Ctrl+V in Bestanden te plakken. Eerder ging alleen het pad als tekst mee, waardoor plakken niets deed.
- Ze worden klaargezet in `~/.cache/kingstra/klembord` aan de andere kant (alleen de laatste kopie). Boven 2 GB gaat er niets mee; gebruik dan ‘Naar … sturen’. Boven 50 MB krijg je een melding als het klaar is.
- Tekst en afbeeldingen werken zoals voorheen.

### Opruimen: kapotte koppelingen en rommel in de repo
- De updater haalt nu bij elke run kapotte symlinks weg in `~`, `~/.config`, `~/.local/bin` en `~/.local/share/applications` die naar een map in kingstra-dots wezen die er niet meer is (zoals `~/.config/swaync`). Alleen dode links die echt in de repo wezen; verder wordt niets aangeraakt.
- Een per ongeluk meegecommit shellcheck-pakket (`.whl`) is uit de repo-root gehaald.

### Laptop krijgt een eigen menu
- De gekoppelde machine (`kingstra koppel`) heeft nu een eigen paneel, net als de telefoon, in plaats van een pil in Snelle instellingen. Je opent het via de railknop, de knop in de statusstrip of Matte-bovenbalk, of Menu › Snel schakelen › Andere machine › Menu openen.
- Bovenaan staan de naam, of hij bereikbaar is (snelle ssh-check, hooguit elke 10 s zolang het paneel open is), of delen aan staat en aan welke kant hij staat.
- Tegels: delen aan/uit, bestanden sturen, venster daar openen (het paneel sluit eerst, zodat het juiste venster meegaat), plaats naast je schermen (Beeldschermen), bladeren in Bestanden en status. Bestanden op het dropvak slepen stuurt ze naar Downloads op de andere machine.
- Nog niet gekoppeld: één knop "Koppelen…" die het koppelen in een terminal start.

### Batterijwaarschuwingen op de laptop
- Nieuw: `kingstra-battery-watch` waarschuwt op batterij bij **20%** (gewone melding), **10%** (kritieke melding die blijft staan, ook met Niet storen aan, met geluid) en **5%** ("bij 3% gaat de laptop slapen"). De meldingen vervangen elkaar in plaats van te stapelen en tonen de resttijd als die bekend is.
- Bij **3%** telt hij 60 seconden af met een knop "Uitstellen (10 min)" en gaat de laptop daarna vergrendeld in slaapstand. Lader erin tijdens het aftellen: niets gebeurt. Na wakker worden eerst 5 minuten rust.
- Lader erin: de meldingen verdwijnen en alle drempels gaan opnieuw scherp.
- Alleen de eigen laptopbatterij telt (geen muis of headset); op de pc doet hij niets. Start bij inloggen.
- Meldingen in het eiland en de pop-ups tonen nu ook de knoppen van een melding (zoals "Uitstellen"), een kritieke melding schuift vóór de wachtrij en is duidelijk rood, ook tijdens gamen komt een kritieke melding door, en batterijmeldingen krijgen een batterij-icoon. Een melding die de app zelf sluit laat geen lege "?"-kaart meer achter.
- Aanpassen in `~/.config/kingstra/batterij.json`, bijvoorbeeld `{"waarschuwingen": [25, 10, 5], "slapen": 3, "actie": "suspend"}` (`"slapen": 0` = nooit vanzelf slapen, `"aan": false` = helemaal uit). Proberen: `kingstra-battery-watch test 20|10|5|slapen` (slapen telt af maar slaapt niet).

### Reparaties (11 nov)
- Bestanden toonde de dataschijven dubbel: als bladwijzer "data1/2/3" én onder Apparaten als "Data 1/2/3". De installer/updater zet geen bladwijzer meer voor een schijf die /etc/fstab al zichtbaar maakt (`x-gvfs-show`) en haalt zo'n eerder gezette bladwijzer weg.
- Snelle instellingen opent weer in één beweging: de indeling en de laatste meting (helderheid, volume) staan er meteen, in plaats van dat het paneel in stappen groeide.
- Vanzelf › "Zuinig op batterij" zag de batterij van een draadloze muis aan voor een laptopbatterij. Apparaatbatterijen tellen niet meer mee; wat de batterijstand overschrijft, wordt buiten /run bewaard zodat een herstart het energieprofiel niet op zuinig laat hangen.
- Zen-modus overleeft geen herstart meer: stond hij nog aan, dan zet het inloggen alles terug (bureaubladwidgets, niet storen, balk).

### PC en laptop koppelen (eerste deel: muis, toetsenbord, klembord, bestanden)
- Nieuw: `kingstra koppel <machine> [links|rechts]`. Eén keer op één machine draaien (bijvoorbeeld `kingstra koppel titus links` op de pc); de andere kant wordt via ssh meteen mee ingesteld.
- **Muis en toetsenbord** schuiven over de schermrand naar de andere machine met lan-mouse (versleuteld, alleen de gekoppelde machine mag erin). Vastgelopen? Linker Ctrl+Shift+Super+Alt tegelijk haalt de muis terug.
- **Klembord** loopt mee, tekst en afbeeldingen tot 20 MB (`kingstra-klembord`-dienst). Kopieën uit een wachtwoordmanager gaan niet over het netwerk.
- **Bestanden**: de andere machine staat als map in de zijbalk van Bestanden (sftp), rechtsklik › Scripts › "Naar Laptop" (of "Naar PC") stuurt de selectie naar Downloads daar, met een melding en een knop Openen. Ook: `kingstra koppel stuur <bestand...>`.
- **Railknop "Naar Laptop"** (alleen zichtbaar als je gekoppeld bent): sleep bestanden op de knop, of klik om ze te kiezen. In een eigen rail-indeling komt de knop onderaan; verslepen kan in Instellingen › Rail-indeling.
- **Venster ook daar openen**: toetsenbordmenu › Vensters › "Dit venster ook openen op de andere machine" (of `kingstra koppel open`). Opent dezelfde app aan de andere kant; bestanden uit dat venster en links gaan mee. Een venster echt overslepen kan op Wayland niet.
- **Beeldschermen** toont de andere machine als extra scherm. Sleep hem naar links, rechts, boven of onder je schermen en druk op Toepassen; beide machines nemen de nieuwe kant over. Ook: `kingstra koppel kant links|rechts|boven|onder`.
- Toetsenbordmenu › Snel schakelen › "Andere machine (pc ↔ laptop)": bestanden sturen, venster openen, plaats, delen aan/uit, status.
- **Snelle instellingen** heeft een pil voor de andere machine: klik zet delen aan of uit, het pijltje toont bestanden sturen, venster daar openen en plaats naast je schermen. Nog niet gekoppeld? Dan opent de pil een terminal die vraagt naar de naam van de andere machine.
- **Bovenbalk (Matte)**: stil laptop-icoon zodra je gekoppeld bent (licht op als delen aan staat). Klik opent Snelle instellingen, bestanden erop slepen stuurt ze erheen.
- `kingstra koppel status`, `aan`, `uit`, `vergeet`.
- De installer (fase 12) installeert lan-mouse, zet de ssh-server aan en plaatst het script en de twee diensten. Die starten bij inloggen alleen als er een koppeling is.

### Updater: kiezen en zien wat er gebeurt
- `kingstra update` begint met een keuzemenu: **1 Alles** (systeem, AUR, Flatpak en dotfiles; Enter), **2 Alleen dotfiles** (config, shell en scripts plus de installer, geen pakketupdates), **3 Proefdraai** of **q** stoppen. Onder de keuzes staat hoeveel pakketupdates er klaarstaan en of er net nieuwe dotfiles zijn opgehaald.
- Zonder menu: `kingstra update dotfiles` of `kingstra update alles` (ook `--dotfiles` / `--alles`). Zeg je nee op "Updates installeren?", dan vraagt hij of je dan alleen de dotfiles wilt.
- Vooraf staat het plan in één regel; de venstertitel toont de stap ("Kingstra update 4/10 · Systeempakketten").
- Arch/AUR is gesplitst in **Systeempakketten** (pacman als dienst) en **AUR** (yay), elk met eigen uitkomst.
- De voortgangsregel zegt nu in gewone woorden wat pacman doet (pakketlijsten ophalen, downloaden, sleutels controleren, installeren: <pakket>, afronden) met een lopende tijd, en bij de AUR welk pakket er gebouwd wordt (1/2, 2/2). pacman draait via `stdbuf`, zodat zijn uitvoer meteen doorkomt in plaats van in blokken.
- **Kernel-stap**: zodra de oude opstartbestanden weg gaan verschijnt één vaste regel "Kernel-stap begonnen (1 tot 3 minuten). Zet de pc niet uit; dit venster sluiten mag". Daarna toont de regel welk preset en welke hook mkinitcpio bouwt.
- Elke stille stap meldt na afloop hoe lang hij duurde; het eind toont de totale tijd.
### Telefoonpaneel opnieuw (KDE Connect)
- Nieuwe opbouw in de stijl van Batterij & energie: kaart met naam, status, batterij (balk met laadglans), mobiel netwerk en aantal meldingen.
- Gekoppeld maar weg? Dat staat er nu duidelijk, met uitleg en een knop **Opnieuw zoeken** (ook rechtsboven). Koppelverzoeken van de telefoon kun je accepteren of weigeren, met de code erbij.
- Tegels: Zoek telefoon, Klembord, Bestand (meerdere tegelijk), Bladeren (bestanden van de telefoon via sshfs), Sms (direct typen en sturen), Gesprekken (KDE Connect SMS) en Testbericht. Een tegel draait tijdens het werk en toont een vinkje als het gelukt is.
- Media van de telefoon: titel, vorige/afspelen/volgende en het volume van de telefoon.
- Meldingen van de telefoon in het paneel: wegvegen, en antwoorden waar de app dat toestaat.
- Het paneel opent meteen met de laatst bekende stand en haalt alles nu via D-Bus op in plaats van kdeconnect-cli (was ruim 2 seconden "Zoeken…").
- Kaart **Scherm** in hetzelfde paneel, met status en één knop per richting:
  - **Telefoon op pc** (scrcpy): de eerste keer met kabel en USB-foutopsporing, daarna via wifi. Verschijnt als zwevend venster "Telefoon"; het scherm van de telefoon gaat zolang uit (spaart batterij) en bij stoppen gaat het meteen weer aan.
  - **Pc op telefoon** (wayvnc): alleen op het Tailscale-adres, dus alleen je eigen apparaten. Op de telefoon een VNC-app zoals AVNC. Blijft aan tot je op Stoppen drukt.
- Installer zet sshfs, scrcpy en wayvnc er optioneel bij.
- **Telefoonknop in de balken:** in de rail (onderdeel "Telefoon", te verplaatsen in de rail-indeling), in de statusstrip zonder rail en in de Matte-balk naast Bluetooth. Toont de batterij onder het icoon en het aantal meldingen als bolletje; grijs als de telefoon weg is. Klik opent het paneel Telefoon; bestanden op de railknop slepen stuurt ze naar de telefoon. Alleen zichtbaar als er een gekoppelde telefoon is. De stand komt elke 20 s van de pc zelf; KDE Connect wordt er niet door gestart.
- **Zuinig voor de telefoon:** bij de eerste verbinding zet de pc onderdelen uit die de telefoon onnodig wekken: pc-meldingen naar de telefoon, pc-volume en pc-muziek doorgeven, contacten synchroniseren, opdrachten, en muis/toetsenbord op afstand (werkt onder Hyprland niet en gaf duizenden logregels). Het klembord gaat niet meer bij elke kopie automatisch naar de telefoon (ook geen wachtwoorden); de tegel Klembord stuurt het nog wel. Opnieuw toepassen: `phone.py zuinig <id>`.
- Het paneel vraagt alleen de pc om de laatst bekende stand; zolang het open staat gaat er niets naar de telefoon behalve wat je zelf aanklikt.

### Update kan de opstart niet meer slopen
- Op 10 november stopte pacman midden in een kernel-update: de oude kernels waren al van /boot gehaald, de nieuwe nog niet neergezet. De pc toonde daarna in het opstartmenu alleen "Reboot Into Firmware Interface". Hersteld via een live-USB met `pacman -S linux linux-lts`.
- `kingstra update` werkt de repo-pakketten (waaronder de kernels) nu bij als losse systemd-dienst (`kingstra-pacman`). Het updatevenster sluiten breekt pacman daardoor niet meer af. yay doet daarna de AUR. Een volgende run wacht tot een nog lopende dienst klaar is.
- Bij elke start controleert de updater of iedere geïnstalleerde kernel op /boot staat. Ontbreekt er een, dan biedt hij aan die meteen terug te zetten met `sudo pacman -S <kernel>`.
- `kingstra-health` noemt als herstel nu `sudo pacman -S <kernel>` in plaats van `mkinitcpio -P`. Dat laatste werkt niet meer als de preset ook weg is.

### Sneltoetsen volgens jouw grammatica (novemberronde 2)
- **Muziekpaneel: Super+Ctrl+P** (P van player). Een paneel is een kiezer, dus Ctrl. Super+Shift+M doet niets meer.
- **Vastleg-studio: Super+Ctrl+Print.** Gewoon **Print** legt weer meteen een gebied vast (opslaan en kopiëren, met voorbeeldmelding). Super+Print, Shift+Print, Ctrl+Print en Super+Shift+R blijven zoals ze waren.
- **Zen aan/uit: Super+Shift+Z** in plaats van Super+Alt+Z (aan/uit is direct doen).
- Menu, spiekbriefje en `docs/keybindings.md` noemen de nieuwe toetsen.

### Thema-effecten uit Hyprland 0.57
- Elk thema heeft nu een eigen soort blur achter vensters: **Neon** een bewegend noorderlicht (aurora), **Matte** acryl, **Organic** berijpt glas, **Paper** en **Mono** de gewone rustige blur. Bij **Organic** wiebelen vensters zacht als je ze sleept.
- Uit te zetten in Instellingen › Uiterlijk › Thema-effecten in vensters, of met `kingstra effecten uit`. In de Spelen-stand gaan ze vanzelf uit en daarna weer aan.

### Verende panelen en eiland
- Panelen en het eiland lopen nu verend uit: ze schieten een klein stukje door en veren terug, ook als je halverwege naar een ander paneel springt. Dichtgaan blijft rustig, en de launcher blijft snel en strak.
- Aan of uit in Instellingen › Uiterlijk › Panelen en beweging › **Verende panelen**, of met `kingstra veren aan|uit`. Geldt meteen, voor elk thema.

### Zwevende werkruimte met dock
- Nieuwe indeling **Zwevend** in Super+Z (en in "volgende indeling": tegels, scrollen, ruimtelijk, zwevend). Alle vensters op die werkruimte zweven, ook nieuwe; terug naar een andere indeling legt ze weer in tegels. De keuze blijft na een herstart.
- Op zo'n werkruimte staat onderaan een afgerond **dock** met je vastgezette apps uit de launcher, de open vensters van die werkruimte (stip = actief, klik = focus) en een knop naar alle apps. De rail blijft gewoon; op andere werkruimtes is het dock weg en klikt de onderkant door.

### Eiland: één plek voor "wat gebeurt er nu"
- Korte bevestigingen (schermafbeelding gemaakt, indeling gewisseld, modus aangesprongen, "Telefoon niet bereikt") verschijnen nu in het eiland, met hun knop **Ongedaan maken** erin, in plaats van als losse kaart rechtsboven. Een gewone melding blijft een melding. Met de muis erop blijft hij staan; rechts- of middenklik haalt hem weg.
- Groeit er een paneel uit dezelfde rand, dan komt de oude kaart rechtsboven. `kingstra eiland feedback uit` zet de oude kaart terug.

### Scherm delen in Kingstra-stijl
- Als Teams, de browser of OBS je scherm wil delen, verschijnt nu een eigen kiezer in de shell in plaats van de kale portal-kiezer: tabbladen **Scherm**, **Werkruimte** (als je Hyprland-portal dat kan) en **Venster**, elk met live voorbeeld. Tab of 1/2/3 wisselt, pijltjes en Enter kiezen, Esc annuleert. Draait de shell niet, dan komt de oude kiezer.
- Zolang je deelt staat er een **rode stip in het eiland** ("Je deelt je scherm").
- De installer schrijft `~/.config/hypr/xdph.conf` (een eigen xdph.conf blijft staan) en start de portal opnieuw, behalve als je op dat moment deelt.

### Telefoon koppelen (KDE Connect)
- Nieuw paneel **Telefoon** (Snelle instellingen › Telefoon, of het menu onder Snel schakelen): per telefoon de batterij en knoppen voor laten afgaan ("zoek mijn telefoon"), klembord sturen, bestand sturen en een testbericht. Koppelen… opent KDE Connect voor de eerste koppeling.
- Meldingen van je telefoon komen in het gewone meldingencentrum. Alles gaat via je eigen netwerk. De dienst start niet vanzelf bij het inloggen, maar zodra je het paneel opent, en blijft dan de rest van de sessie aan. De installer zet `kdeconnect` en `zenity` erbij.

### Pdf ondertekenen
- Rechtsklik op een pdf › **Openen met › PDF ondertekenen** (ook in de launcher). Opent de pdf in Xournal++; teken je handtekening met de pen of plak een bewaarde met Ctrl+V, en sla op met Bestand › Exporteren als pdf. Het origineel blijft heel en Papers blijft de standaard pdf-app.
- `kingstra-pdf-sign --handtekening <foto>` bewaart een handtekening (bijsnijden gaat vanzelf); die staat daarna bij elke pdf klaar op het klembord. De installer zet Xournal++ erbij.

### Hotspot in Snelle instellingen
- Nieuwe pil **Hotspot**: één tik deelt de verbinding van deze pc via wifi. Het pijltje toont een QR-code om met je telefoon te scannen, plus naam en wachtwoord. De verbinding heet "Kingstra-hotspot" en onthoudt naam en wachtwoord, dus je telefoon vindt hem de volgende keer vanzelf. Lukt het niet (niet elke wifi-kaart kan een hotspot zijn), dan zegt een melding dat. Installer zet `qrencode` erbij. Zoals elke pil te verbergen of te verplaatsen in de bewerkmodus.

### Vensterwisselaar met voorbeelden (Super+Ctrl+Tab)
- Een rij afgeronde kaartjes met een live voorbeeld van elk open venster, meest recent eerst, over alle werkruimtes. Houd Super+Ctrl vast en tik Tab om verder te gaan (Shift+Tab terug); loslaten springt naar het gekozen venster. Pijltjes, Enter en klikken werken ook, en typen filtert op titel of app. Vensters op een andere werkruimte tonen hun beginletter.
- Alt+Tab (vorige werkruimte), Super+Tab (overzicht) en Super+W (vensterlijst met geparkeerde vensters) blijven zoals ze waren. Ook in het menu onder Vensters.

### Schijfruimte zichtbaar en veilig opruimen
- **Instellingen › Systeem › Ruimte** (`kingstra settings ruimte`): per schijf een afgeronde balk met wat er vrij is (groen, geel boven 80%, rood boven 90%), de grootste mappen in je persoonlijke map (klik opent de map), en een lijst met wat veilig weg kan, elk met hoeveel het oplevert: AUR-bouwcache, pakketcache, systeemlogboek, Docker (alleen als hij al draait, meten start hem niet), Spotify-cache, miniaturen en de prullenbak. Opruimen is één knop; stappen die een wachtwoord nodig hebben openen een terminal.
- `kingstra ruimte` geeft hetzelfde overzicht in de terminal. Meten gebeurt met lage prioriteit en wordt bewaard, zodat de pagina meteen iets laat zien.

### Bovenbalk zuiniger in rust
- **De shell las vier kleine statusbestanden elke 75 tot 125 ms opnieuw**, per scherm (sneltoetsen, feedback, volume-OSD in het eiland, spiekbriefje). Gemeten op Joris' pc kostte dat samen ongeveer 8 van de 15% CPU die de bovenbalk in rust gebruikte. Nu kijkt één `inotifywait` naar die bestanden en leest de shell ze alleen als er echt iets verandert; de oude poll blijft als rustig vangnet (elke 2 s). Zonder inotify-tools werkt alles zoals vroeger.

### Pushen vanaf de laptop
- **`kingstra github-login`**: eenmalig inloggen bij GitHub. Je krijgt een code, je browser opent github.com/login/device en je typt hem in. Daarna werkt `git push` vanuit ~/kingstra-dots gewoon (git gebruikt de login van de GitHub-CLI; een ssh-adres wordt https). `--check` kijkt alleen. De updater zet `github-cli` en het commando neer.

### Rustiger geluidspaneel
- **Wisselen tussen koptelefoon en speakers staat meteen onder de volumeschuif**, als knopjes met de naam van elke uitgang. Je hoeft de lijst met uitvoerapparaten niet meer open te klappen. De lijst zelf (poorten, volume per apparaat) blijft achter het pijltje.
- **Testtoon, Route herstellen en de equalizer staan samen onder Geavanceerd**, ingeklapt. Er is niets weggehaald.

### Launcher onthoudt wat je gebruikt
- **Bij een leeg zoekveld staan je laatst gebruikte menuacties en instellingen bovenaan** (maximaal vier, met "Recent"), daaronder de apps zoals altijd op gebruik gesorteerd.
- **Emoji**: `:` zonder woord (of Super+.) toont je laatst gebruikte emoji.
- **Tekstveld zoals in een terminal**: Ctrl+W haalt het vorige woord weg, Ctrl+U alles voor de cursor, Ctrl+A en Ctrl+E springen naar begin en eind.

### Indeling per werkruimte als één begrip
- **Volgende indeling**: `kingstra indeling volgende` (en `vorige`), of in het toetsenbordmenu onder Vensters, wisselt de werkruimte van tegels naar scrollen naar ruimtelijk werkvlak en weer terug. Is het ruimtelijk werkvlak niet geladen, dan slaat hij dat over. Een eigen sneltoets komt er pas als je die kiest.
- **Elke indelingswissel geeft een korte melding** ("Werkruimte 3 · Scrollen"), ook vanuit de snap-kiezer (Super+Z) en Super+Alt+S.
- **De rail laat het zien**: een werkruimte die niet gewoon tegelt krijgt rechtsboven in zijn knop een klein icoontje (scrollen, ruimtelijk, 50/50 en zo), en een werkruimte met geparkeerde vensters een open oranje ringetje rechtsonder. Bij hover blijft de knop zoals hij was.

### Pdf's niet meer in Firefox
- **Een gedownloade pdf opent niet meer vanzelf in Firefox.** Hij wordt opgeslagen in Downloads; klik je erop in Firefox' downloadlijst of in Bestanden, dan opent hij in Papers. Firefox' eigen pdf-lezer staat uit (`pdfjs.disabled`) en `kingstra-firefox-optimize` zet de pdf-regel in elk profiel van "in Firefox openen" op "opslaan". Werkt na de volgende `kingstra update` en een herstart van Firefox.
- Volumepaneel: de cache van het paneel (laatste stand meteen tonen bij openen) werkte niet door een QSettings-fout bij het opstarten; hij heeft nu een eigen bestand.

### Volume scrollen in de Matte-bar
- In de Matte-stijl regel je het volume nu met het muiswiel boven het volume- of muziekicoon rechts in de bar: 5% per wielklik. Andere knoppen in die bar reageren niet op het wiel.
- De hovertekst loopt nu live mee met het volume tijdens scrollen (Matte-bar en strip).
- Scrollen in de rail/strip blijft 1% per klik; omdraaien van de scrollrichting gooit een halve klik niet meer mee.

### Eigen Games-paneel
- **De Games-knop opent nu ons eigen paneel** in plaats van quickshell-games-launchers. Je ziet de hoesjes van je geïnstalleerde games uit Steam (ook Flatpak), Heroic (Epic, GOG, Amazon), Lutris en games uit het appmenu, laatst gespeeld eerst. Typen zoekt, pijltjes kiezen, Enter of klik start. Onderaan staan CPU, GPU en RAM. Ook het menu (Systeem → Games) en de gamepad-knop in de balk openen dit paneel.
- `kingstra-games list` geeft dezelfde lijst als JSON en `kingstra-games launch <id>` start een game. Er wordt niets gedownload: hoesjes komen uit de lokale cache van Steam en Lutris, bij Heroic uit de bibliotheek die Heroic al bewaart.
- **quickshell-games-launchers-git en python-vdf gaan eruit** bij de volgende `kingstra update`. Ze bouwden bij elke update opnieuw en python-vdf bouwt niet meer op de huidige Python.
- CI: de smoke-tests draaien weer helemaal groen in Arch (`cmp`, nep-ninja voor de zoomtest, en de dicteertest gaf bij het opruimen ten onrechte een fout). Een mislukte test wordt aan het eind bij naam genoemd.

### Spiekbriefje bij Super vasthouden, tweede poging
- **Houd Super ongeveer 0,8 s vast** zonder iets anders te doen en de belangrijkste sneltoetsen verschijnen; loslaten sluit het. Deze versie legt **geen extra bind op bestaande toetsen** (dat brak op 3 november Super+Q). Alleen Super_L en Super_R zelf krijgen een bind. Het briefje blijft weg als je de muis beweegt, met Super scrollt of sleept, of als er een ander venster of andere werkruimte actief wordt (Super+1, Super+pijl, Super+Q). Op een volledig scherm verschijnt het nooit.
- Een nieuwe test controleert dat elke toets maar één bind heeft (`tests/smoke/spatial-binds.lua`).

### Installer getest in een schone Arch
- **Bij elke push** draait op GitHub een check in een verse Arch-container: bestaat elk pakket dat de installer kan installeren nog in de Arch-repo's of de AUR (zoals whisper.cpp dat ineens whisper-cpp heette), en loopt de installer in `--dry-run` door alle fases, met een pc- en een laptopprofiel. Zo valt een fout op vóór hij op je laptop komt. (`tests/ci/arch-check.sh`)

### Afgebroken update
- **Stopt een update halverwege** (terminal dicht, laptop in slaap, stroom weg), dan zegt de volgende `kingstra update` bij welke stap en wanneer hij stopte, met het log van toen. Daarna loopt hij gewoon opnieuw; alle stappen zijn veilig om te herhalen en wat al klaar was gaat snel.
- **Achtergebleven pacman-slot** (`/var/lib/pacman/db.lck` zonder pacman erachter, "unable to lock database") wordt herkend en na een vraag weggehaald.

### Proefdraai: kingstra update --check
- **`kingstra update --check`** (of `--proef`) loopt na wat de echte update kan laten mislukken, zonder iets te installeren of de dotfiles te veranderen: ruimte op / en /boot (bij een kernel-update), of de zoom-plugin de nieuwe Hyprland-versie kent (de fout van 4 november), eigen dotfiles-commits die niet op GitHub staan, eigen wijzigingen in bestanden die de update ook verandert, syntaxfouten in de nieuwe installer, AUR-afhankelijkheden die nergens meer bestaan, openstaande .pacnew-bestanden, een openstaande herstart en mislukte diensten. Handig vóór een update op de laptop.

### Dotfiles blijven niet meer ongemerkt achter
- **Een commit die al op GitHub staat met een andere hash** (zoals een patch van de laptop die vanuit de cloud is gepusht) hield de dotfiles-update tegen: de updater meldde "Dotfiles bijgewerkt" maar haalde niets op. Nu ziet hij dat het dezelfde wijziging is, bewaart de oude stand als branch `kingstra-voor-update-<datum>` en zet de dotfiles gelijk met GitHub. Eigen wijzigingen in bestanden blijven zoals altijd staan.
- **Echt eigen commits** die niet op GitHub staan geven nu een gele regel ("N eigen commit(s) die niet op GitHub staan; dotfiles niet bijgewerkt") in plaats van een groen vinkje.

### kingstra rapport
- **`kingstra rapport`** maakt één tekstbestand in je persoonlijke map met wat nodig is om een mislukte update of opstart te begrijpen: versies, dotfiles-stand, gezondheid, mislukte diensten, opstartitems, de waarschuwingen en het einde van het laatste update-log, installerwaarschuwingen en de fouten van deze en de vorige opstart. Iets wat op een wachtwoord of sleutel lijkt wordt weggelaten. In een Wayland-sessie staat het bestand meteen op je klembord om in de chat te plakken.

### Update-uitvoer klopt beter
- Fase **14b Vangnet** heet weer 14b; hij stond als tweede "15" naast Afronden.
- Pakketcache opruimen geeft één regel met wat het opleverde, in plaats van twee keer de ruwe "finished"-melding van paccache.
- Flatpak opruimen zegt "Geen ongebruikte Flatpak-runtimes" in plaats van de Engelse melding over gepinde runtimes, die op een fout leek.

### Inlogscherm kwam niet na herstart
- **Grijs scherm, SDDM startte niet** (4 november, eerste herstart met het opstartvangnet). Oorzaak: de koppeling die het opstartbeeld liet staan tot het inlogscherm (`sddm.service.d/kingstra-plymouth.conf` met `plymouth quit --retain-splash`). Live bevestigd: zonder dat bestand komt SDDM direct. De installer zet hem niet meer en haalt hem weg waar hij al stond (ook op de laptop bij de volgende update). Tussen opstartbeeld en inlogscherm kan nu weer kort zwart zitten.
- **Opstartmenu staat 2 seconden in beeld** in plaats van verborgen (`timeout 0`): spatie vasthouden werkte op Joris' pc niet, waardoor het menu onbereikbaar was toen het nodig was.
- **Opstart wordt alleen nog goedgekeurd als het inlogscherm of Hyprland echt draait.** Eerst was "SDDM-dienst actief" genoeg, en zo werd de start met het grijze scherm toch als geslaagd gemarkeerd en viel het vangnet niet terug.

### Zoom-plugin voor Hyprland 0.57.1
- **"Native zoom niet beschikbaar" na de update van 4 november**: het bouwscript kende alleen Hyprland 0.56.2 en 0.57.0 en weigerde 0.57.1 zonder te proberen. Daardoor werkten knijpzoomen en meeschuiven met twee vingers niet. Elke 0.57.x bouwt nu uit dezelfde bron; per versie een eigen build in de cache.

### Dicteren typt live mee
- **Kort op Super+H tikken start live dicteren**: elke zin wordt getypt zodra je even pauzeert (ongeveer 0,6 s stilte), terwijl je doorpraat. Nog een keer tikken stopt; na vijf minuten stopt het vanzelf. Voorheen gaf een korte tik alleen "Te kort".
- **Vasthouden werkt als voorheen, maar sneller klaar**: zinnen worden al omgezet terwijl je praat, dus na loslaten hoeft alleen de laatste zin nog. De tekst wordt pas na loslaten getypt (0,6 s marge), omdat getypte letters met Super nog ingedrukt als sneltoetsen zouden binnenkomen.
- Het knippen bij pauzes en omzetten doet `shared/scripts/kingstra-dictate-live.py`; geen nieuwe pakketten of sneltoetsen. Test: `tests/smoke/dictate-live.sh`.

### AUR-bouwcache groeit niet meer ongemoeid door
- **`kingstra-aur-cache`** ruimt de bouwcache van yay op (`~/.cache/yay`, op de laptop 16 GB). Weg gaan mappen van pakketten die niet meer geïnstalleerd zijn, downloads en bouwmappen (debs, jars, AppImages, `src/`), en gebouwde pakketten op de nieuwste drie per pakket na, zodat `kingstra rollback --system` blijft werken. Zonder opties laat het alleen zien wat weg kan; `--clean` ruimt op.
- **De updater vraagt het bij het opruimen**, naast wezen en de pakketcache, met hoeveel ruimte het oplevert. Het herstelmenu (Ruimte maken) gooit de cache niet meer helemaal leeg maar gebruikt hetzelfde script.

### Ruimtelijk werkvlak op de laptop: meeschuiven en ontdekbaar
- **Drie vingers schuiven het werkvlak, zonder Super** (Joris' keuze). Op een ruimtelijk werkvlak gaat het beeld mee met je vingers, alle kanten op; bij optillen klikt het vast als het dicht bij een plek is. Op een gewone werkruimte wisselt drie vingers opzij van werkruimte; omhoog of omlaag doet niets. **Vier vingers zijn weg**, en daarmee ook de viervingerveeg naar de magische werkruimte. Super+drie vingers is overbodig en ook weg. Kent Hyprland geen Lua-gebaren, dan blijft de gewone drievinger-werkruimteveeg werken.
- **Drie vingers omhoog/omlaag doen niets meer.** Ze openden het overzicht en het controlecentrum, en wie vier vingers neerzet begint vaak met drie: zo kwam er steeds ongevraagd een paneel tevoorschijn. Overzicht blijft Super+Tab, het controlecentrum een klik op de bovenbalk. Drie vingers opzij wisselt nog van werkruimte.
- **Super + twee vingers schuift het werkvlak mee met je vingers**, als een kaart, in plaats van per gebaar één hele plek te springen. Bij optillen klikt het op een plek vast als je er dichtbij bent. Uitgezoomd werkt een gewone tweevingerscroll zo, ook zonder Super. Dit zit in de zoom-plugin; `kingstra update` bouwt hem opnieuw.
- **Gebaren werken ook op een leeg werkvlak** of als een zwevend venster de focus heeft. Knijpen, vier vingers en Super+drie vingers keken eerst naar het actieve venster en deden zonder venster niets.
- **Eenmalige uitleg**: de eerste keer op een ruimtelijk werkvlak verschijnt een melding met de gebaren (op een pc zonder touchpad de muisbediening). `~/.config/hypr/scripts/werkvlak-hint.sh --reset` laat hem nog een keer zien.
- **Spiekbriefje (Super vasthouden)** heeft een blok Werkvlak: twee vingers, wiel, Ctrl+wiel, Ctrl+slepen, Shift+wiel, en zonder Super knijpen en vier vingers.

### Update breekt niet meer af op een optioneel pakket
- **Super+Q (en alle Super-toetsen) bleven dood** doordat Hyprland vastzat in de Citrix-modus `passthrough` zonder Citrix-venster. De Citrix-bewaker keek naar zijn eigen geheugen in plaats van naar de echte stand; na een herstart van de bewaker of een Super+Escape bleef de modus hangen. Nu zet hij de gewone toetsen terug zodra een gewoon venster focus krijgt, en ook bij het starten.
- **Maar één update tegelijk.** Een tweede `kingstra update` (bijvoorbeeld uit Instellingen terwijl er in een terminal nog een liep of gepauzeerd stond) zegt nu dat er al een draait, in plaats van ernaast te gaan wachten op sudo, git en de installer.
- **quickshell-games-launchers-git wordt niet meer elke keer opnieuw gebouwd** als de geïnstalleerde commit al de nieuwste van de bron is (de AUR noemt r138, de bron heeft r80).
- **Knop "Dotfiles update" terug** op Instellingen › Systeem › Updates (draait bootstrap, zoals vroeger).
- **Fixes werken meteen, niet pas de keer daarna.** De updater haalde de dotfiles pas op ná Arch/AUR en draaide de rest van de run met zijn oude code. Daardoor leek het alsof je steeds een oude versie bijwerkte. Nu haalt hij eerst de dotfiles op en start hij zichzelf opnieuw met de nieuwe versie, in hetzelfde log.
- **Configbestanden samenvoegen**: bij een `.pacnew` biedt de updater nu ook [s]amenvoegen aan (standaard als het kan). Basis is de nieuwe versie, met jouw eigen regels erin: in `pam.d/sudo` blijft de vingerafdrukregel (`pam_fprintd`) staan, in `locale.gen` blijven je talen (zoals en_US) aan. Je ziet het resultaat eerst; de oude versie blijft bewaard. Bij JSON of grote verschillen kies je zelf (`kingstra-pacnew-merge`).
- **Geen valse bootfout meer bij een unified kernel image.** De controle na de update zocht `initramfs-linux.img`, maar de laptop start met een UKI (`/boot/EFI/Linux/arch-linux.efi`, `default_uki` in de mkinitcpio-preset). Hij kijkt nu naar dat bestand.
- **AUR-updates lopen weer.** Vóór de AUR-build ververst de updater de PGP-sleutels van de pakketten met een update (firefox-bin faalde op Mozilla's nieuwe subsleutel, "unknown public key"). Hij installeert ook bouwpakketten die de AUR-maintainer vergeten is te noemen (skwd-daemon eist `qt6-tools`).
- **Dicteren**: whisper.cpp heet in de Arch-repo nu `whisper-cpp`; het oude AUR-pakket bestaat niet meer. De installer neemt `whisper-cpp` uit extra (vangnet: `whisper.cpp-git`).
- quickshell-games-launchers-git blijft als update verschijnen omdat de AUR-versie (r138) nieuwer lijkt dan wat de bron echt levert (r80). Dat ligt bij de maintainer; het herinstalleert alleen hetzelfde pakket en kan geen kwaad.
- **Bestandskiezer gaat weer open.** Open- en opslaan-vensters liepen via `xdg-desktop-portal-gnome` (Nautilus), maar die faalt buiten GNOME zonder terug te vallen: apps meldden dat het kiesvenster niet openging. De portal gebruikt weer de GTK-dialoog; de bladwijzers voor de data-schijven blijven.
- **Een optioneel pakket dat niet lukt, stopt de update niet meer.** `kingstra update` brak af met "yay installeren: whisper.cpp" (code 1). Optionele AUR-pakketten (whisper.cpp, satty, mpvpaper, onlyoffice, heroic, spicetify, vesktop, logiops, python-vdf, de games-launcher en de vangnet-pakketten) geven nu een waarschuwing en de rest gaat door. Aan het eind staat welke niet lukten, met `yay -S …` om het later opnieuw te proberen. Kernpakketten (walker, oh-my-posh, skwd-wall) blijven verplicht.

### Vangnet: eerlijke updates, terugdraaien, back-ups en een rustige opstart
- **De updater zegt eerlijk wat er gebeurde.** Na yay leest hij in `/var/log/pacman.log` wat er echt is bijgewerkt en kijkt hij met `checkupdates` of er nog iets openstaat. Op 2 november meldde hij "bijgewerkt" terwijl er niets was geïnstalleerd (kernel bleef 7.2.11, 88 updates open); dat wordt nu een rode regel met de laatste uitvoer van yay erbij.
- **Terugzetpunt altijd**: de updater vindt `kingstra-snapshot` nu ook in de repo als `~/.local/bin` nog niet is bijgewerkt ("kingstra-snapshot niet gevonden" is weg).
- **Configbestanden samen nalopen**: bij `.pacnew`-bestanden toont de updater per bestand het verschil en vraag je: nieuwe overnemen (oude bewaard als `<naam>.kingstra-<datum>`), eigen houden of later. Met reflector aan wordt een nieuwe mirrorlijst vanzelf opgeruimd.
- **Laatste update terugdraaien**: elke update wordt vastgelegd in `~/.local/state/kingstra/updates/transacties/`. `kingstra rollback --system` zet die pakketten terug naar de vorige versie uit de pakketcache (de cache houdt er nu 3). `kingstra rollback --system --list` toont welke updates terug kunnen.
- **Controle na de update** (`kingstra-health --after-update`): draait de shell, staan alle kernels met initramfs op `/boot`, is er ruimte op `/boot` en `/`, zijn er mislukte diensten. Bij een echte fout biedt de updater meteen terugdraaien aan. Elk uur draait dezelfde check als melding (`kingstra-health.timer`), ook voor back-up, schijfgezondheid en "al 14 dagen niet bijgewerkt". `kingstra gezondheid` toont hem.
- **Opstartvangnet** (systemd-boot): drie nieuwe items, Kingstra, Kingstra (veilig) met de LTS-kernel en Kingstra herstel. Een nieuwe kernel krijgt drie pogingen (boot counting); `kingstra-boot-ok.service` keurt de start goed als het inlogscherm draait. Lukt het drie keer niet, dan start de pc vanzelf de veilige kernel en meldt de shell dat. Het menu verschijnt alleen als je spatie ingedrukt houdt. De bestaande items blijven staan; opties als `root=` komen uit het bestaande item.
- **kernel-modules-hook**: na een kernel-update blijven USB, geluid en wifi werken tot je herstart.
- **Herstelmenu** `kingstra herstel` (ook via de opstartoptie Kingstra herstel, of Ctrl+Alt+F3): laatste update terugdraaien, dotfiles terugzetten, shell resetten, ruimte maken, controle, foutmeldingen, netwerk herstarten, bureaublad starten. `kingstra herstel` was eerst een tweede naam voor `kingstra refresh`; die heet nu alleen nog `refresh`.
- **etckeeper** legt elke wijziging in `/etc` vast (`sudo git -C /etc log`).
- **Back-ups** met restic (`kingstra backup`): elk uur een versie van je persoonlijke map op Data 2, zonder caches, Spotify, Steam, Claude-VM's en `node_modules`. Bewaard: 24 per uur, 14 per dag, 8 per week, 12 per maand. Wekelijks een kopie naar Data 3, en `backup windows` van Data 1 krijgt daar ook een kopie. Is de schijf niet gekoppeld, dan schrijft de back-up nooit naar de SSD. Versies bekijken: `kingstra backup browse` (map `~/Back-up`), één bestand terug: `kingstra backup restore <pad>`. Instellingen per pc: `~/.config/kingstra/backup.conf` (de installer kiest de schijven), eigen uitzonderingen in `backup-exclude.local.txt`.
- **Schijfgezondheid**: smartd bewaakt de SSD en de drie HDD's (korte test elke nacht, lange op zaterdag) en een probleem wordt een melding.
- **Updates alvast downloaden**: `kingstra-update-prefetch.timer` haalt dagelijks de pakketten binnen met `checkupdates -d` (eigen kopie van de database, installeert niets). Bijwerken gaat daarna veel sneller. reflector ververst de mirrorlijst wekelijks.
- **Opstartbeeld**: Plymouth-thema Kingstra met dezelfde vervaagde achtergrond, bol en ringen als het inlogscherm, in je themakleuren. Bij elke themawissel worden de afbeeldingen opnieuw gemaakt (`kingstra-plymouth-sync`); Plymouth leest ze van de systeemschijf, dus de initramfs blijft ongemoeid. Het beeld blijft staan tot het inlogscherm er is, zonder zwart scherm of tekst ertussen.
- **Updates-pagina in Instellingen** (Systeem › Updates; de updateknop in de zijbalk opent hem nu, `kingstra settings updates`): wat er klaarstaat in groepen (Systeem en kernel, Apps, AUR, Flatpak, Kingstra met de nieuwe CHANGELOG-regels in gewone taal), hoeveel al gedownload is, Arch-nieuws sinds je vorige update in een gele balk, de uitkomst van de vorige update en de gezondheidscheck. Bijwerken opent nog steeds een terminal, omdat daar het wachtwoord gevraagd wordt; als die klaar is ververst de pagina zichzelf. Knoppen voor Laatste update terugdraaien en het Herstelmenu staan erbij. Het overzicht maakt `config/quickshell/update_plan.py`.
- **Back-up-pagina** (Systeem › Back-up, `kingstra settings backup`): laatste back-up, aantal versies, ruimte, Nu maken, Versies bekijken, Map sluiten en Tweede kopie nu.
- `kingstra doctor` heeft een blok Vangnet: back-up, schijven, opstartmenu, timers en de opstarttijd. Het BIOS kost op Joris' pc 42 van de 54 seconden; doctor zegt welke BIOS-instellingen dat kunnen inkorten.
- Installer: nieuwe fase `14b_vangnet` zet dit alles bij `kingstra update`.

### Dagelijkse apps in thema
- **Eén bron voor alle apps**: het nieuwe `kingstra-apps-sync` neemt licht of donker, letter, iconen en cursor uit het actieve thema (`~/.config/quickshell/theme.json`) en zet ze in GTK3, GTK4/libadwaita, Qt (qt6ct) en via de portal ook in Electron-apps en Firefox. `hypr/scripts/gtk.sh` zette bij elke login vaste waarden (donker, Fira Sans, Papirus-Dark) en overschreef zo het thema; nu past die alleen het bewaarde app-profiel toe (`~/.local/state/kingstra/app-profile.json`). **Paper is nu ook in je apps licht.**
- **Qt-apps krijgen je kleuren**: Hyprland zet `QT_QPA_PLATFORMTHEME=qt6ct`, en qt6ct gebruikt het matugen-palet, de letter en de iconen van het thema. De Quickshell-schermen zetten dit voor zichzelf uit (`pragma Env`), zodat de shell zijn eigen stijl houdt.
- **Vorm van het thema in apps** (variant "vol"): `~/.config/gtk-{3,4}.0/kingstra-shape.css` geeft knoppen, velden, kaarten, menu's en lijsten de hoeken van het thema (Mono en Neon hoekig, Organic en Paper rond met pilknoppen), randen bij thema's met sterke lijnen, compacte of ruime maten, gloeiende focusranden bij Neon en vette titels. Dezelfde maten gaan naar Firefox, VS Code, Vesktop en Spotify.
- **Alles wisselt live mee**: na een thema- of wallpaperwissel lezen open GTK-apps (Nautilus, dialogen, Loupe, Papers) hun stijl opnieuw in, wisselen VS Code en Vesktop direct, en krijgen mappen hun nieuwe kleur. Qt-apps en Firefox' vorm pakken het op bij de volgende start.
- **VS Code als echt Kingstra-thema**: een lokale extensie (`kingstra.kingstra-theme`, eenmalig geïnstalleerd met `code --install-extension`) met werkbalk- én syntaxkleuren uit je palet, licht of donker volgens het thema, en de mono-letter van het thema als editorletter. In `settings.json` verandert alleen `workbench.colorTheme` (en `editor.fontFamily` als je die niet zelf had gezet); commentaar blijft staan. De oude kleurenmix in `settings.json` wordt eenmalig opgeruimd. Kies je zelf een ander thema, dan blijft dat.
- **Firefox**: userChrome krijgt vorm, letter en focusgloed van het thema; de nieuwe-tabbladpagina krijgt je wallpaper, je kleuren en dezelfde hoeken (`firefox/chrome/userContent.css`), zonder advertenties of nieuwsfeed. Tabbladen blijven boven.
- **Vesktop en Spotify**: een gegenereerd Vencord-thema (`~/.config/vesktop/themes/kingstra.theme.css`, vanzelf aangezet, andere thema's blijven aan) met kleuren, letter en vorm; Spicetify krijgt dezelfde letter, hoeken en gloed bovenop de bestaande kleuren.
- **Vaste set dagelijkse apps**: de installer zet Loupe (foto's), Papers (pdf), Teksteditor (tekst) en Showtime (video) neer en maakt ze eenmalig standaard. Een eigen keuze daarna blijft bij een update staan.
- **Mappen, dialogen en schijven**: mapiconen nemen de accentkleur van het thema over (een eigen Papirus-afgeleide in `~/.local/share/icons`, zonder root). Gekoppelde data-schijven (`/mnt/data*`) staan met hun naam in de zijbalk van Nautilus en elke dialoog.
- Smoke-test `tests/smoke/apps-sync.sh`.

### Losse eindjes: Systeem naar het prestatiepaneel, spiekbriefje bij Super
- **Het controlecentrum heeft geen tabblad Systeem meer.** Alles daaruit staat nu in het prestatiepaneel: de zwaarste processen (nu vijf, met geheugen), en onder **Meer details** de verbinding, het IP-adres, de belasting, de kernel en per GPU belasting, temperatuur en VRAM. Het knopje 󰍛 links in het controlecentrum opent het prestatiepaneel. Het paneel scrolt als het scherm te laag is.
- **Spiekbriefje bij Super vasthouden: teruggedraaid.** De eerste versie legde een extra bind op elke Super-toets, en Hyprland verving daarmee de echte binds (Super+Q en andere deden niets meer). `binds.lua` is weer precies zoals ervoor; `hypr/lua/super-hold.lua` en `SuperCheatSheet.qml` staan er nog maar worden niet gebruikt.

### Schermen opgeruimd: Sfeer, Instellingen en Uiterlijk
- **Super+A heet nu Sfeer** en heeft nog drie rijen: Thema, Wallpaper en "Wat ga je doen" (Werken, Kijken en luisteren, Spelen, Zen). Pijltjes, 1–3 en Enter werken; een klik past het meteen toe. Thema's met eigen aanpassingen krijgen een stip.
- **De losse themakiezer en modekiezer zijn weg**, net als hun toetsen `Super+Ctrl+T` en `Super+Ctrl+M`, want Sfeer doet hetzelfde. `Super+Shift+T` (volgend thema) en de grote wallpaperkiezer (`Super+Ctrl+W`, of "Alle…" in Sfeer) blijven. `kingstra theme` en `kingstra mode` zonder naam openen Sfeer.
- **Ongedaan maken**: na een wissel van thema, stand, wallpaper of een knop in Uiterlijk staat in de melding rechtsboven een knop Ongedaan maken (`hypr/scripts/feedback.sh --undo`).
- **Instellingen** zijn ingedeeld naar wat je wilt regelen: Start, Uiterlijk, Bureaublad, Schermen, Geluid, Netwerk en Bluetooth, Invoer en sneltoetsen, Meldingen en rust, Systeem. Dieper liggende pagina's (Per scherm, Zijbalk-indeling, Kleurstijl, Alle onderdelen) open je vanaf de hoofdpagina en hebben een knop terug.
  - Start: acht grote tegels en "Vaak gezocht". Het oude Overzicht (dubbel met Super+A) is weg.
  - Bureaublad (nieuw): zijbalk verbergen en wat erin staat, indeling van de werkruimte, Vanzelf (spel, batterij, scherm delen) en de speler. Scrollbreedte en vastklikken onder Geavanceerd.
  - Meldingen en rust (nieuw): niet storen, nachtlicht (verhuisd van Schermen) en per app Normaal, Stil, Nooit of Altijd.
  - Per scherm (onder Schermen) houdt alleen wat echt per scherm verschilt.
- **Uiterlijk**: vijf knoppen voor het actieve thema met een voorbeeld ernaast: Accentkleur, Licht of donker, Rondheid, Ruimte en Lettertype. Alle themavariabelen blijven onder Geavanceerd.
- **Eigen thema-aanpassingen blijven nu bewaard bij een update.** Ze staan niet meer in de thema-toml in de repo (die zet `kingstra update` terug), maar per thema in `~/.local/state/kingstra/theme-overrides/<thema>.json`. `kingstra-theme-read` en `kingstra-matugen-run` leggen ze over het thema heen; `kingstra-theme-update --reset <thema>` (knop Origineel terug) haalt ze weg.
- **Snelle instellingen** vanuit de zijbalk tonen nu precies hetzelfde als het controlecentrum: dezelfde knoppen, volgorde, uitklap en bewerkmodus.
- Woorden: rail heet in de schermen nu **zijbalk**, mode heet **stand**.

### Vastleg-studio en sneltoetsen
- Nieuw: Print opent de vastleg-studio. Kies gebied, venster of scherm en foto of opname (met of zonder computergeluid), of gebruik Tekst kopiëren (tesseract, Nederlands en Engels) en Kleur kiezen. Na een foto verschijnt een melding met de afbeelding en de knoppen Bewerken en Map openen; tijdens een opname toont de studio een stopknop met de tijd en het eiland een rode stip. Opnames komen in `~/Videos/Opnames`.
- Nieuwe helper `hypr/scripts/capture.sh` (opnemen met wf-recorder, tekst, kleur); `screenshot.sh` kent nu `--window` en `--preview`.
- Sneltoetsen (keuzes van Joris, geen dubbele toetsen meer):
  - `Ctrl+Print` legt het hele scherm vast; `Super+Shift+P` is daarvoor weg.
  - `Super+Shift+R` start of stopt een opname van een gebied.
  - `Super+.` opent de launcher in de emoji-stand, zoals Win+. (`hypr/scripts/launcher-open.sh`).
  - `Super+Ctrl+Backspace` opent het afsluitmenu in plaats van direct af te melden; Uitloggen staat erin.
  - Herladen alleen nog op `Super+Ctrl+R` (met melding); `Super+Ctrl+B` is vrij.
- De installer/updater (fase 11) installeert `wf-recorder`, `hyprpicker` en `tesseract` met Nederlandse en Engelse taaldata.

### Alles-zoeken in de launcher, klembord plakt en pint
- De launcher zoekt zonder voorvoegsel nu ook in alle acties van het toetsenbordmenu (met de sneltoets erbij, zodat je die leert), in open vensters en in instellingen, en rekent een som meteen uit (`12*7`). Apps blijven bovenaan; de voorvoegsels werken zoals voorheen.
- Het toetsenbordmenu en de launcher delen één lijst met acties: `shellsurface/MenuTree.js`.
- Klembord (Super+V): Enter kopieert én plakt meteen in het venster waar je was (terminals met Ctrl+Shift+V), Shift+Enter of klikken kopieert alleen. Teksten vastpinnen met het speldje of Ctrl+P; vastgepinde staan bovenaan en schuiven niet weg (`~/.local/state/kingstra/clipboard-pins.json`, maximaal 30).

### Dicteren (Super+H)
- Nieuw: houd Super+H vast en praat; bij loslaten wordt het omgezet en getypt waar je cursor staat. Werkt in elke app, ook Citrix en Teams, omdat de tekst als toetsaanslagen binnenkomt (`wtype`; met `"paste": true` in `~/.config/kingstra/dicteren.json` via het klembord).
- Draait lokaal met whisper.cpp en het meertalige model `ggml-small-q5_1` (ongeveer 190 MB), standaard Nederlands. De melding rechtsboven laat zien wanneer hij luistert en omzet.
- De installer/updater (fase 11) installeert `whisper.cpp` (AUR) en downloadt het model naar `~/.local/share/kingstra/whisper/`. Overslaan met `ENABLE_DICTATION=false`.

### Modi die vanzelf aanspringen
- Nieuw: `kingstra-auto-mode` (gestart door de sessie) volgt drie regels, elk aan of uit onder Instellingen › Bureaublad › Vanzelf:
  - **Spel → Gaming**: een spel op volledig scherm (Steam, Lutris, Heroic, Wine, gamescope en bekende klassen) zet Niet storen aan, blur, schaduwen en animaties van Hyprland uit en schakelt naar Gaming. Sluit het spel, dan komt de vorige mode en alles terug, met een korte melding.
  - **Batterij → zuinig**: blur en schaduwen uit en energieprofiel ‘zuinig’; aan het snoer weer zoals het was. Alleen op apparaten met een batterij.
  - **Delen → niet storen**: zolang je je scherm deelt (Teams, browser, OBS) zijn meldingen stil. Korte screencast-signalen van schermafbeeldingen en werkvlakminiaturen tellen niet mee.
- Regels in `~/.config/kingstra/auto-modes.json`; actuele stand in `$XDG_RUNTIME_DIR/kingstra-auto-mode.json`.

### Meldingen: uitstellen, regels per app, geschiedenis
- Uitstellen vanaf de melding zelf (knop met het maantje): over 30 minuten, over 1 uur of morgen 08:00. De melding komt dan opnieuw binnen, met tekst en icoon; knoppen van de app vervallen. Overleeft een herstart (`~/.local/state/kingstra/notification-snoozed.json`).
- Regel per app via het label naast de appnaam in het meldingencentrum: Normaal, Stil (alleen in het centrum), Nooit (niet tonen, wel in de geschiedenis) of Altijd (pop-up, ook bij Niet storen). Opgeslagen in `~/.config/kingstra/notification-rules.json`.
- Geschiedenis van de laatste 24 uur met zoeken (knop met de klok); klik zet een melding opnieuw neer. Alleen tekst, geen afbeeldingen.
- Terughalen van de laatst weggeklikte melding: knop in het centrum, toetsenbordmenu en `notification_control.sh recall`.

### Nachtlicht
- Nieuw: 's avonds warmere schermkleuren via `hyprsunset`, aangestuurd door `kingstra-nightlight`. Volgt een schema (standaard 21:00–07:00) en vloeit in twintig minuten in en uit; met de hand schakelen vloeit in twee seconden en geldt tot het volgende schemamoment.
- Schakelaar "Nachtlicht" in Snelle instellingen (controlecentrum en paneel); instellingen voor schema, begin, einde en warmte in Instellingen › Apparaten › Beeldschermen. Opgeslagen in `~/.config/kingstra/nachtlicht.json`.
- De installer/updater (fase 03) installeert `hyprsunset`; de sessie start de daemon.

### Inlogscherm in het huidige thema
- Het SDDM-inlogscherm is opnieuw opgebouwd als spiegel van het vergrendelscherm: intro met een bol en ringen die openspringen, dezelfde klok, concentrische ringen die rood kleuren bij een fout, avatar links met naam, statusbol (vingerafdruk/slot) en een wachtwoordpil met bolletjes, en onderaan dezelfde glazen pillen. Alles schaalt mee met de schermbreedte zoals `Scaler.qml`. Na een geslaagde login vervaagt het scherm naar de basiskleur.
- Thema volgt de shell: `kingstra-sddm-sync` schrijft nu ook `Style.qml` uit `~/.config/quickshell/theme.json` (lettertype zoals `ThemeConfig.textFont`, animatietempo, licht/donker, gloed, Neon-scanlijnen). Paper krijgt een lichte waas in plaats van een zwarte.
- Kleuren gebruiken dezelfde rollen als het vergrendelscherm (`surface_container*`, `primary`); een oud `Colors.qml` valt netjes terug.
- Sessie-pil wisselt tussen sessies, een pijl wisselt van gebruiker (bij meer dan één), toetsenbordpil toont CAPS, en een slaapstand-pil als SDDM die aanbiedt. Gebruikers en sessies worden via rolnamen gelezen in plaats van rolnummers (de sessienaam viel daardoor altijd terug op ‘Hyprland’).
- Uitrol: de sync kopieert bij elke thema- of wallpaperwissel ook het ontwerp (`Main.qml`, `qmldir`) naar `/usr/share/sddm/themes/kingstra`; de installer/updater (fase 10) doet dat met back-up.
- Fix: de schermvolgorde op het inlogscherm klopte niet. Xorg (NVIDIA) nummert connectoren anders dan Hyprland (DP-1/3/4 tegen DP-0/2/4), en als het serienummer niet overeenkwam viel de koppeling terug op de naam, zodat schermen werden overgeslagen of verwisseld. `Xsetup.py` herkent nu ook Hyprlands `0x…`-serienummer uit de EDID-kop, koppelt wat overblijft per connectorsoort op poortvolgorde en schrijft de koppeling naar het SDDM-log. Wordt actief na `kingstra update` (fase 10 plaatst `/usr/local/libexec/kingstra-sddm-xsetup`).
- Nieuwe smoke-test `tests/smoke/sddm-greeter.sh` laadt het inlogscherm met nep-SDDM-objecten (PySide6) en controleert wachtwoord, vingerafdruk, fout, sessiekeuze, gebruikerswissel en Esc; draait ook de bestaande `sddm-sync.py`.
### Instellingen opgeruimd: dubbele knoppen
- Mode (Office, Gaming, Media) kies je alleen nog in Overzicht, en per scherm in Bediening. Sessie toont welke mode actief is.
- Bediening: de snelkoppelingen onder ‘Hele desktop’ (Thema, Wallpaper, Sneltoetsen, Beeldschermen) zijn weg, want die staan al in de zijbalk. Het wallpaper-effect bij scrollen staat alleen nog per scherm in Bediening, niet meer ook in Overzicht.
- Geluid: de losse knop ‘Mute output’ is weg; dempen zit op de volumekaart zelf. Over: de knop ‘Update uitvoeren’ is weg; die staat onder Updates.
- Onderhoud toont alleen Shell herstarten en Kleuren opnieuw maken. Alleen de bar herladen, status verversen en verwijderen staan onder ‘Meer onderhoud’.
- Kortere, gewone teksten bij Overzicht, Bediening, Netwerk en Updates.

### Instellingen opgeruimd: Uiterlijk
- Uiterlijk heeft nu twee pagina's: Thema (kiezen en toepassen) en Aanpassen. Aanpassen vervangt de oude Bar-pagina en de thema-editor, en zegt bovenaan altijd welk thema je bewerkt en of dat je actieve thema is.
- Aanpassen heeft vier groepen met Nederlandse namen en een korte uitleg per instelling: Kleuren (licht/donker, kleurstijl, contrast, welke wallpaperkleur, icoonthema), Letters, Vensters (rondheid, rand, ruimte, vervaging) en Strook en panelen (strook boven/onder/uit en hoogte, rail links/rechts en breedte, rondheid, dekking, animatie, randen, glas, gloed, effecten). Keuzes zijn ronde knoppen in plaats van uitklaplijsten met technische waarden. Basisstijl, dichtheid, oppervlak, schaduw en marges staan onder Fijnafstelling; alle themavariabelen en de Matugen-sjablonen onder een uitklapblok.
- Weggehaald uit Instellingen omdat ze in de huidige shell niets doen (alleen de oude bar, die bij elk thema verborgen is, las ze): barpositie, -hoogte, -breedte (‘floating’), -vorm, boven- en onderrand, klokstijl, topbar-stijl, bar-doorzichtigheid, deeltjes, ambient-effect, effectcyclus, hover-reactie, drawer, moduledichtheid, werkruimte-weergave, rail-accent en textuur. De waarden blijven in de themabestanden staan en worden bij opslaan ongewijzigd teruggeschreven.
- Fix: plus/min en typen in getalvelden met kommagetallen (letterafstand, contrast, doorzichtigheid, animatiesnelheid e.d.) werden nooit opgeslagen, omdat de eigen knoppen van `ThemedSpinBox` geen `valueModified` stuurden. Dat doen ze nu.
- ‘Kleuren en lettertypes…’ in Overzicht opent nu Aanpassen › Kleuren in plaats van de themakiezer. Diepe links als `thema/fonts`, `bar` en `thema/effects` komen op de juiste groep uit.

### Instellingen overzichtelijker
- De zijbalk van Instellingen heeft zes tabbladen in plaats van tien: Overzicht, Bediening, Uiterlijk, Apparaten (Beeldschermen, Geluid, Invoer, Netwerk), Sneltoetsen en Systeem (Sessie, Tijd & weer, Updates, Onderhoud, Over). Het oude Geavanceerd heet nu Onderhoud.
- Technische keuzes staan per pagina in een uitklapbaar blok (nieuw `settings/AdvancedSection.qml`, rond met draaiende pijl en zacht openschuiven), zodat de pagina eerst de gewone keuzes laat zien:
  - Thema: de hele thema-editor (lettertypes, kleuren, rondheid, bar, karakter, effecten), alle themavariabelen en de Matugen-templates onder ‘Thema aanpassen’.
  - Bar: klokstijl, boven- en onderrand, topbar-stijl en het thema dat je bewerkt.
  - Beeldschermen: statuskaarten, layout herstellen, status verversen en werkruimtes vastzetten per scherm.
  - Geluid: losse uitvoer- en invoerapparaten en volume per app onder ‘Alle apparaten en apps’.
  - Invoer: rechtsklik op het touchpad en dode toetsen (nu in het Nederlands).
  - Tijd & weer: het weer staat bovenaan, tijd- en datumnotatie zit in het uitklapblok.
  - Sessie: vergrendelen, scherm uit en slaapstand per energieprofiel.
  - Onderhoud: Kingstra verwijderen en de configuratiedetails.
  - Bediening: wat achter Meer wegschuift en de extra railknoppen.
- Er is geen instelling verdwenen. Zoeken in Instellingen en in de launcher (`/`) klapt het juiste blok vanzelf open; diepe links als `kingstra-settings open invoer/invoer` doen dat ook. `geavanceerd`, `apparaten`, `systeem` en `onderhoud` zijn geldige paginanamen.

### Wifi-, bluetooth- en batterijpaneel in de nieuwe stijl
- Het netwerkpaneel (Wi-Fi, Bluetooth, bedraad) is opnieuw gebouwd in de vormtaal van Snelle instellingen en Geluid & media: afgeronde tegels, Matugen-themakleuren (Wi-Fi in de kleur van de Wi-Fi-tegel, Bluetooth in die van de Bluetooth-tegel) en ThemeConfig-animaties. De oude radar met zwevende kaarten is weg. Bovenin een aan/uit-schakelaar en tabs met een glijdende markering; Tab wisselt nog steeds Wi-Fi en Bluetooth, en `/tmp/qs_network_mode` blijft de modus sturen.
- Wi-Fi: de huidige verbinding als kaart met uitklapbare details (signaal, beveiliging, IP, band in GHz) en een knop om te verbreken; daaronder de netwerken, sterkste eerst. Nieuw: een wachtwoordveld in de rij bij een onbekend beveiligd netwerk (ook na een mislukte poging), ‘Opnieuw zoeken’, opgeslagen netwerken vergeten, en een duidelijke foutmelding als verbinden mislukt. `wifi_panel_logic.sh` meldt daarvoor per netwerk `known`.
- Bluetooth: verbonden apparaten als kaart met batterijbalkje, audioprofiel en MAC; daaronder ‘Gekoppelde apparaten’ (klik = verbinden, vergeten bij hover) en ‘In de buurt’ (klik = koppelen) met naamloze apparaten onderaan. De echte foutmelding van `bluetooth_panel_logic.sh --connect` komt nu in beeld. Zoeken stopt weer als het paneel sluit of je van tab wisselt; de oude popup liet het aan staan. De apparaaticoontjes zijn Nerd Font-iconen geworden (de oude mix viel deels terug op een CJK-teken).
- Bedraad netwerk staat als derde tab in hetzelfde paneel; `EthernetView.qml` is daarin opgegaan.
- Het batterijpaneel is ook nieuw: een kaart met percentage, status en resterende tijd, een batterijbalk met glans tijdens het opladen en een puls onder 15%, plus verbruik in watt en batterijconditie als UPower die meldt. Helderheid en volume gebruiken de gedeelde schuifregelaar, het energieprofiel een keuzebalk met glijdende markering (het idle-profiel volgt nog steeds). Vergrendelen, slaapstand, herstarten en afsluiten werken nog met ingedrukt houden (kort op Afsluiten = slaapstand); uitloggen klapt open met je gebruikersnaam.
- Beide panelen hebben een terugknop naar Snelle instellingen en bepalen zelf hun maat, zodat de blob van PanelHost er netjes omheen groeit.
### Shell-intro
- De shell vliegt niet meer met een overshoot van boven het scherm in. Oorzaak: de Hyprland-regel die laaganimaties voor Quickshell uitzet matchte alleen de naam `quickshell`, terwijl de shell-lagen `quickshell:kingstra-…` heten. Die lagen (en de bureaubladwidgets) hebben nu `no_anim`.
- In plaats daarvan komt de shell zelf binnen: het kader strijkt vanaf net buiten de schermranden op zijn plek neer terwijl het opkomt (schaal 1,04 → 1, zacht uitlopend, geen doorschieten). Bij een themawissel speelt een korte, zachte versie. Klok en mediakaart op het bureaublad komen daarna rustig op. De duur volgt de animatiesnelheid van het thema.

### Bestandsbeheer in thema
- Fix: Nautilus en andere GTK-apps kregen nooit de matugen-kleuren. Matugen schreef `~/.config/gtk-{3,4}.0/colors.css`, maar er was geen `gtk.css` die het laadde, en `adw-gtk-theme` (het ingestelde GTK3-thema `adw-gtk3-dark`) werd niet geïnstalleerd. Installer-fase 08 linkt nu `config/gtk-{3,4}.0/gtk.css` (importeert `colors.css`) en installeert `adw-gtk-theme`.
- Installer-fase 11 maakt Nautilus de standaard voor mappen (`xdg-mime`) en installeert `ffmpegthumbnailer` voor video-miniaturen.

### Schijven en Docker
- Losse schijven, intern of via USB, worden bij het inloggen en zodra ze verschijnen vanzelf gekoppeld onder `/run/media/$USER/<label>` en staan zo in de zijbalk van Files. Dat doet het nieuwe `kingstra-disks watch` vanuit de sessiestart; een polkit-regel (`/etc/polkit-1/rules.d/50-kingstra-udisks.rules`) laat een lokale gebruiker in `wheel` daarvoor koppelen en uitwerpen zonder wachtwoord. Formatteren, partitioneren en ontgrendelen blijven een wachtwoord vragen. (udiskie is hiervoor niet geschikt: dat slaat interne schijven over.) Overgeslagen: de systeemschijf, swap, schijven uit `/etc/fstab`, EFI-, Microsoft reserved- en herstelpartities, partities kleiner dan 512 MB en versleutelde schijven. `kingstra-disks status` laat zien wat er gekoppeld zou worden.
- Docker start niet meer bij het opstarten: de installer zet `docker.service` uit en `docker.socket` aan, zodat de daemon pas start zodra iets `docker` gebruikt. Dat scheelt ook het wachten op `network-online` in de opstartketen.

### Albumhoezen zonder crash
- Fix: de bar crashte een paar keer per dag zodra Spotify een nieuwe hoes doorgaf. Qt 6.12 laadde de https-hoes in zijn afbeeldingenthread en liep daarbij vast in OpenSSL (SIGSEGV/SIGABRT bij het inlezen van de certificaten). Het nieuwe `ArtCache` laat curl de hoes in een eigen proces downloaden naar `~/.cache/kingstra/covers` en geeft alle spelers, het eiland, het controlecentrum, de desktopwidget en het lockscreen een lokaal pad. De shell zelf maakt geen https-verbinding meer voor hoezen, en elke hoes wordt maar één keer opgehaald voor alle schermen. Hoezen die 30 dagen niet gebruikt zijn worden opgeruimd.

### Sessielog en schijfruimte
- Fix: `~/.local/state/kingstra/session.log` groeide ~33 MB per uur (bijna 1 GB). Het eiland, de feedbackmelding en het werkvlakoverzicht herladen elke 90–200 ms een bestand dat pas bestaat na de eerste melding, en elke mislukte poging schreef een foutregel. Die FileViews loggen nu geen leesfouten meer (`printErrors: false`).
- `kingstra-session-start` draait het sessielog bij elke start weg zodra het boven 20 MB komt; de laatste 2 MB blijven bewaard in `session.log.1`.
- Fix: de shell-bewaker meldde ‘bar crasht steeds’ terwijl de bar draaide. Na een crash herstart Quickshell zichzelf onder een kale procesnaam die het zoekpatroon miste; de bewaker vraagt de instantie nu ook via `qs ipc show` voordat hij herstart.
- Sessie hervatten zet apps van de ‘echt sluiten’-lijst (standaard ChatGPT) niet meer terug bij het inloggen. ChatGPT kwam zo na elke start mee op en vrat de eerste twee minuten 5 GB RAM en veel CPU.
- Fix: `island-probe.sh` zocht elke 3 s met `find /proc/*/fd` naar een open camera; dat brak geregeld af met coredumps. Het kijkt nu alleen als er een `/dev/video*` is, en dan met `fuser`.

### Werkvlak: camera blijft op een lege plek
- Fix: scrolde je naar een lege plek op het ruimtelijk werkvlak en opende en sloot je daarna een scratchpad (kladblok, Spotify, Discord), dan sprong het beeld terug naar het laatste venster. Hyprland geeft dat venster dan weer focus, en de camera volgde die focus omdat het venster buiten beeld stond. Focus die terugkomt door een scratchpad te sluiten, van werkruimte te wisselen of een zwevend venster te sluiten verplaatst de camera nu niet meer. Klikken, Super+pijlen en nieuwe vensters volgen nog wel.

### Werkvlak: touchpad en aanraakscherm
- Op een ruimtelijk werkvlak schuiven vier vingers het beeld vrij in beide richtingen; knijpen zoomt uit (vingers naar elkaar) of terug naar 100%. Super+drie vingers blijft hetzelfde schuiven doen. Tweevingerscroll blijft bij de app zolang het beeld op 100% staat, en drie vingers blijven werkruimte, overzicht en controlecentrum.
- Uitgezoomd schuift een tweevingerscroll één pagina naar het volgende venster, dezelfde stap als Super+wiel, in plaats van de inhoud van het verkleinde venster te scrollen. Super+twee vingers doet die stap ook op 100%. Knijpen zoomt nog; een kleine vingertrilling verandert de schaal niet meer. Het muiswiel blijft in het document scrollen.
- Buiten het ruimtelijk werkvlak togglet een verticale viervingerveeg nog steeds de magische werkruimte.
- Op een aanraakscherm (Hyprland 0.57) schuiven twee vingers het beeld en knijpen ze om te zoomen. Eén vinger blijft de app bedienen. Een veeg vanaf de rand, de balk en de kaart zelf worden niet overgenomen.
- In de werkvlakkaart sleept één vinger het zicht, lang indrukken verplaatst een app, en twee vingers zoomen. De resetknop is groot genoeg om te tikken.

### Cassettespeler en discman naast de draaitafel
- De cassette heeft nu echte dikte (12 mm): als hij uit het klepje komt zie je de bovenkant en zijkanten, in het perspectief van de speler; kanten die van je af kijken vallen weg.
- Album wisselen gaat nu zoals bij de echte apparaten, op de mediakaart en schermvullend (in hetzelfde camera-perspectief als de speler). Walkman: eject, het klepje (bijna het hele front, scharnier onderaan) kantelt naar je toe, de cassette schuift omhoog uit het klepje en verdwijnt, je ziet het vak met spoelassen, koppen en aandrukrollen, de nieuwe cassette schuift erin en het klepje klikt dicht. De cassette is een hele cassette met schroefjes en koppenopening. Discman: OPEN schuift, de motor remt af, het deksel klapt om het scharnier achter omhoog (schermvullend zie je dan de onderkant), de cd gaat van de as omhoog en weg, je ziet de lade met as en laserlens, de nieuwe cd gaat erop en het deksel gaat dicht. De cd heeft nu de echte maat (bijna zo groot als het deksel, het venster toont het midden) met een gat voor de as. Fix: de opdruk en het hoesmasker van de cd hadden geen binnengat (Canvas tekent geen volle cirkel tegen de klok in).
- Hout blijft hout: de Organic-koptelefoon is weer naturel walnoot (en het leer donkerbruin), met hooguit een zweem van de themakleur, ook als het palet paars is. Openen en sluiten is rustiger: de koptelefoon wordt niet meer elk beeldje opnieuw berekend maar staat vast in de eindstand en fade pas in als de speler stilstaat; tijdens de beweging tekenen de vormen met de goedkopere renderer.
- Fix: de schermvullende speler was live zwart-wit en zonder arm of nerf. Sinds de speler in een Loader zit, bond `mocha: mocha` in de Component aan zijn eigen (lege) property in plaats van aan de kleuren van het venster. De id heet nu `stageColors`; nieuwe smoke-test `qml-self-binding.sh` vangt dit soort bindingen.
- Spelerkeuze per thema (nieuw `PlayerChoice`, opgeslagen in `~/.local/state/kingstra/player-style`): te kiezen in Super+A (kaart ‘Speler · dit thema’), in Instellingen › Bediening en in de schermvullende speler zelf, met wisselknoppen rechtsboven (of Tab); de mediakaart wisselt mee. De oude keuze per scherm geldt alleen nog als er voor het thema niets gekozen is.
- Alle spelers bepalen hun uitvoering nu op één plek (`ThemeConfig.deviceLook`), naar het gekozen thema; de kleine speler keek naar het thema en de grote naar de stijlfamilie, waardoor de grote live een andere uitvoering kon tonen dan Organic.
- Elk thema heeft nu een koptelefoon naast de speler, in de eigen stijl: Neon donker met een gloeiende lijn, Paper vlak papier met inktlijnen, Mono mat kunststof; Organic houdt de houten kappen. De Organic-spelers zijn niet meer altijd bruin maar volgen de themakleuren (walkman en discman allebei in de primary container).
- Hoofdband opnieuw naar een echte koptelefoon: de schuifstukken lopen recht in het verlengde van de schelpen en de band maakt een smalle U (zo breed als de afstand tussen de schelpen, ongeveer even lang als breed), staand op zijn kant. De schelpen liggen dichter bij elkaar en zijn nog maar een klein beetje gedraaid.
- Koptelefoon is aangesloten: het snoer loopt van tafel omhoog en de stekker zit in de aansluiting (discman: in de rand bij PHONES, walkman: bovenop, die aansluiting zit nu links). De band is kleiner en strakker, zodat hij weer in verhouding is met de schelpen.
- Koptelefoon ligt erbij alsof iemand hem net heeft neergelegd: ovale schelpen (8 x 10 cm, de houten schaal loopt iets taps toe, bol kussen), elke schelp anders gedraaid en de band buigt mee. Het snoer is langer, krult in een lus over tafel en zwaait voor de speler langs naar een echte 3,5 mm-stekker; het snoer wordt over de speler heen getekend.
- Koptelefoon in exact hetzelfde perspectief als de speler: schelpen, kussens en de houten kap liggen via een homografie op tafel en de zijkanten komen uit de camera; het perspectief is minder sterk, zodat dingen aan de rand van het beeld niet meer scheeftrekken. Faden gebeurt als één geheel.
- Eén camera voor speler en koptelefoon: alles staat op dezelfde tafel met echt perspectief, schuin gedraaid en van iets boven. De walkman is nu een echte doos (front via een homografie op de camera, bovenkant met knoppen en zijkant met wiel in hetzelfde perspectief); de discman draait ook schuin, met de knoppen op de rand die meelopen met de ronding en het deel dat naar je toe wijst. De koptelefoon gaat door dezelfde camera. De overgang draait vanuit recht van voren (walkman) of recht van boven (discman) naar de eindstand.
- Cassettespeler is veel dunner (de kast was zo dik als de doos waar hij in zat), de knoppen bovenop zijn kleiner en het volumewiel zit nu echt in de zijkant: een geribbelde schijf met de as van voor naar achter, waarvan een stuk uit de kast steekt (nieuw `SideWheel.qml`).
- Discman: knoppen, aansluiting en opschrift op de voorrand volgen de ronding (ze staan hoger naar de zijkant, kantelen mee en worden smaller), en de tekst op het deksel loopt langs de rand.
- De houten koptelefoon heeft nu een echte verhouding tot de speler (breder dan de walkman of discman, grotere schelpen) en ligt ernaast in plaats van erachter; speler en koptelefoon staan samen in het midden.
- Cassettespeler staat nu rechtop zoals een moderne draagbare speler (FiiO CP13): een gekleurd front met een pilvormig venster waardoor je de cassette en het label ziet, een teller en lampje op het front, en een kast met diepte waarvan je de bovenkant en rechterzijkant ziet. Bovenop staan ronde knoppen als echte cilinders (⏏ ◀◀ ▶ ▶▶, play in het accent en vergrendeld) en de koptelefoonaansluiting; het volumewieltje steekt uit de zijkant. Slepen over het venster spoelt. Nieuw: `CylinderKey.qml` en een staande modus in `DeviceStage.qml`, die de bovenkant en zijkant in de tweede fase laat uitvouwen.
- Discman is nu rond zoals de klassieke Sony: rond deksel met venster en daaronder de lcd, OPEN/HOLD-schuifjes en lampje op de rand, ronde knoppen en het wieltje op de gebogen voorrand. Hij staat iets rechter (24° in plaats van 38°). De tijd op de lcd vloeit over van groot naar klein in plaats van te springen.
- Houten koptelefoon is opnieuw gemaakt en echt 3D: cilindrische schelpen met leren kussen en houten kap met nerf, een leren band op zijn kant met stiksel en metalen rand, metalen vorken en schuifstukken, snoer met stekker en een zachte schaduw op tafel. Hij ligt in hetzelfde perspectief als de speler.
- Organic: walkman en discman zijn nu van warm, mat kunststof in aardetinten met geborsteld metaal in plaats van hout; schermvullend ligt er een houten koptelefoon als versiering naast (`WoodHeadphones.qml`).
- Nieuwe spelers op de mediakaart en schermvullend: een draagbare cassettespeler (walkman, `shellsurface/CassetteDeck.qml`) en een discman (`shellsurface/DiscDeck.qml`). Klein en groot hebben dezelfde vorm; de grote groeit uit de kaart in dezelfde fases als de draaitafel (groeien, kantelen en uitvouwen, details als laatste) en start pas na de eerste getekende frames.
- Keuze per scherm in Super+A onder "Muziek op dit scherm": Speler volgt thema, Platenspeler, Cassettespeler, Discman of Alleen hoes. `kingstra cassette` en `kingstra discman` openen ze direct schermvullend (nog een keer sluit), net als `kingstra vinyl`; ook in het toetsenbordmenu. De screensaver opent de speler die op de kaart staat.
- Cassettespeler: heldere cassette met titel (lopend) en artiest op het label; het tapepakket krimpt links en groeit rechts met de voortgang en de kleinste spoel draait het snelst. Pianotoetsen ⏏ ◀◀ ▶ ▶▶ (play blijft ingedrukt; ◀◀/▶▶ vorige/volgende, vasthouden windt zichtbaar), een mechanische teller, een tapebalk om te slepen en een volumewieltje.
- Discman: rookglazen deksel met de hoes als opdruk op de draaiende cd (het licht op glas en spiegelring staat stil), een lcd met nummer, lopende titel, artiest, tijd en een balk om te spoelen, OPEN/HOLD-schuifjes en op de voorkant ⏮ ⏯ ⏭ ⏹ en een volumewieltje.
- Gedeeld: `DeviceStage.qml` (podium met fases, perspectief en een voorkant die de afgeronde kast volgt), `SeekControl.qml` (spoelen zonder terugspringen), `VolumeWheel.qml`, `MarqueeText.qml`, `WoodGrain.qml` en `TapeReel.qml`. Alle uitstekende delen gebruiken DeckKey/Extruded; kleuren per thema uit primary, accent 2, tertiary en de containers; draaien per frame, nerf en naven één keer getekend.

### Draaitafel: gedetailleerder en schermvullend
- 33/45 toeren is nu gedeeld tussen de kleine en de grote speler en wordt onthouden (`~/.local/state/kingstra/vinyl-rpm`); sluiten springt niet meer van single naar lp.
- De meedraaiende camera schuift de zichtbare zijkanten van knoppen, arm, lampje en schuiven mee; knoppen in een rij blijven op hun plek.
- Zijwanden van knoppen en onderdelen zijn altijd donkerder dan de belichte kap, ook als een thema een lichte zijkleur geeft. Neon, Paper en Mono nagelopen.
- Fix: bij het groot maken klapte de voorkant de andere kant op dan de bovenkant. Nu draait hij als één kast mee: zelfde richting, zelfde hoeveelheid.
- Afspeelknop heeft één play/pauze-icoon en blijft ingedrukt staan zolang er muziek speelt, zoals op een echte draaitafel. START en de gekozen 33/45-knop vergrendelen op dezelfde manier.
- Tweede kleur is nu accent 2 uit de wallpaper (Matugens secondary lag vaak gelijk aan primary); de mat gebruikt de accent-2-container, het hout houdt de secondary-container.
- Lichter: de stroboscoopring (72 stippen) en de groeven zijn elk één keer getekende canvassen in plaats van tientallen losse rechthoeken; de groeven staan buiten de draaiing (ringen zien er gedraaid hetzelfde uit) en dubbele ringen zijn weg. Zijwanden van knoppen en uitstekende delen hebben hooguit 12 laagjes.
- De draaitafel gebruikt meer van het thema dan alleen het accent: hout en mat uit de secondary-container, crème knoppen met tertiary-container, metaal met secondary, label en lampje in tertiary, element en 33/45-ledjes in secondary. Op het display zijn titel, artiest en tijd elk een eigen themakleur, en de achtergrond krijgt een zachte gloed uit beide containers.
- De overgang tussen klein en groot loopt in fases: eerst groeit de platte speler naar zijn plek, dan kantelt hij en vouwt de voorkant uit, en pas aan het eind komen 33/45, merk en volumetekst erbij (bij sluiten andersom). De hoekradius loopt mee, zodat de bovenkant niet ineens verandert. De animatie start pas als het venster een paar frames heeft getekend.
- Alle uitstekende delen gebruiken nu dezelfde 3D-regels als de knoppen (nieuw `shellsurface/Extruded.qml`): armvoet, pivotkapje, armsteun, volumeschuif, armlift, lampje en 45-adapter hebben echte dikte, een zijkant naar gelang hun plek en een zachte slagschaduw. Display en spoelbalk liggen verzonken in het voorpaneel.
- Knoppen zijn echte uitgetrokken blokjes met een voetuitsparing, zijwanden en een zachte slagschaduw. Op het staande voorpaneel steken ze naar je toe (je ziet de bovenkant en schaduw eronder), bovenop de tafel zie je de voorkant; links of rechts van het midden zie je ook een zijkant. Indrukken duwt de kap terug in de voet.
- Fix: de linkerbovenhoek van de headshell werd afgeknipt, omdat hij buiten het tekenvlak van de arm viel. Het tekenvlak is nu ruimer.
- De naaldhouder stak als een licht puntje schuin onder het element uit; nu zie je alleen een donker naaldpuntje. De vingerlift is een kort lipje in de kleur van de headshell, geen schuin uitstekende lijn meer.
- Knoplabels blijven leesbaar als een knop aan staat: dat zie je nu aan het ledje, de rand en een lichtstreepje onder het icoon.
- De armsteun is een paaltje met schaduw en een gootje, de streepjes bij de volumeschuif zijn dikker en vallen in perspectief niet meer uiteen, en lange titels lopen langzaam door op het display.
- Fix: spoelen haperde. De schaduw van de arm wordt nu één keer getekend en alleen verschoven, in plaats van bij elke stap van het optillen opnieuw met vervaging.
- Fix: de plaat draaide schokkerig. Hij draait nu op het ritme van het scherm, en de stroboscoopring maakt geen sprong meer bij elke omwenteling.
- Headshell en element zijn groter en hebben dikte: een zijkant, een belicht element met glanslijn en een naaldhouder. Armvoet, pivotkapje, volumeschuif, armlift, lampje en 45-adapter hebben licht, schaduw en een zijkant.
- Het lampje staat verder van de draaischijf.
- De mat heeft een eigen tint, zodat een single niet meer wegvalt tegen een zwarte ondergrond.
- De houtnerf wordt op één vaste grootte getekend en geschaald, zodat de kleine speler dezelfde nerf heeft als de grote.
- Organic oogt weer als hout in plaats van futuristisch. De kleuren blijven uit het thema, maar zonder gloed: crèmekleurige knoppen, geborsteld metalen arm en draaischijfrand, een donkere houten rand en duidelijkere nerf.
- Arm en knoppen hebben meer diepte: de buis is belicht als een cilinder, het contragewicht en de armvoet hebben licht en schaduw, en de knoppen hebben een zijkant en een slagschaduw.
- START en 33/45 staan nu in de hoek langs de onderrand, niet meer op de draaischijf. Op 45 toeren gaat de lp eraf en komt er een single van 7 inch op, met een groot gat en de adapter op de as.
- De schuif rechts regelt nu het systeemvolume (slepen of scrollen).
- Het display op de schermvullende speler toont ook de artiest.
- Fix: de grote speler knipperde en schokte bij het openen. De animatie start pas als het venster op het scherm staat, en de kleine speler verdwijnt pas als de grote erover ligt.
- Fix: de spoelbalk sprong bij loslaten eerst terug naar de oude plek.
- Fix: de rand tussen bovenkant en voorkant sluit nu recht aan, zonder verspringing.
- Fix: de glans op de plaat draaide mee; het licht staat nu stil en de plaat draait eronder door.
- Fix: na een plaatwissel of spoelen sprong de naald soms meteen terug op de plaat. De arm zwenkt nu altijd zichtbaar terug.
- Fix: bij een volgend album verscheen soms eerst de nieuwe hoes op de oude plaat. De hoes wacht nu even, zodat de oude plaat eraf gaat en de nieuwe erop komt.
- Fix: de kleuren volgen nu het Matugen-thema. Hout (organic) en neon houden hun vormen, nerf en lichtlijnen, maar messing, walnoot en zwart zijn vervangen door accent- en oppervlaktekleuren uit het palet.
- Fix: bij openen vloog de schermvullende speler eerst van boven binnen. Hyprland animeert die laag niet meer (`no_anim` voor `quickshell:kingstra-vinyl-stage`), zodat alleen de groei vanuit de mediakaart overblijft.
- Fix: met de schermvullende speler open waren de andere schermen niet klikbaar. Hij vraagt toetsenbordfocus nu op aanvraag in plaats van exclusief.
- Fix: klok, mediakaart en draaitafel bleven weg ("VinylStage is not a type"). VinylStage staat nu in shellsurface/; `tests/smoke/qml-unscanned-dirs.sh` vangt typen uit een map die Quickshell geen qmldir geeft.
- De toonarm is gebogen (S-bocht met schuin headshell, vingerlift en contragewicht) en heeft een schaduw die verder wegvalt als de arm omhoog gaat.
- Spoelen gaat als op een echte speler: de arm gaat omhoog, zwenkt naar de nieuwe plek en zakt weer. Je kunt de naald zelf slepen (mediakaart op het bureaublad, Geluid & media en de schermvullende weergave).
- Bij een nieuw album gaat de arm naar zijn steun, schuift de oude plaat eraf en de nieuwe erop.
- Vorm als een klassieke direct-drive draaitafel (zoals een Technics): grote draaischijf links met stroboscoopstippen, gebogen arm met grote voet rechtsboven, armlift, pitch-schuif rechtsonder (±8 %, dubbelklik zet hem op 0), start/stop en 33/45 linksonder, naaldlampje en 45-adapter. De mediakaart op het bureaublad gebruikt dezelfde speler in het klein.
- Afwerking per thema: Organic walnoot met nerf en messing arm, Neon zwart glas met raster, lichtrand en gloeiende arm, Paper inkt op papier met harde schaduw, Mono geborsteld en neutraal.
- De schermvullende speler groeit uit de kleine op de mediakaart: hij komt plat van die plek, kantelt naar achteren en vouwt de voorkant uit; bij sluiten gaat hij weer terug.
- Screensaver: na 120 s zonder invoer terwijl er muziek speelt opent de draaitafel vanzelf en bij de eerste beweging sluit hij weer. `kingstra vinyl auto <seconden>|uit` of het toetsenbordmenu stelt dit in. Video die het scherm wakker houdt, houdt ook dit tegen.
- Nieuw: schermvullende draaitafel als screensaver, in voor/bovenaanzicht met langzaam meedraaiende camera. Open hem met de knop rechtsboven op de mediakaart, `kingstra vinyl` of het toetsenbordmenu. De voorkant heeft een display, een spoelbalk met naaldje (slepen tilt de arm op) en werkende knoppen; bovenop zitten 33/45 en start/stop. Spatie speelt/pauzeert, ← → spoelt 10 s, N/P volgend/vorig, Esc of klik ernaast sluit.

### Rail: indeling per thema
- De rail wordt nu opgebouwd uit een opgeslagen indeling per thema (`RailLayout.qml`, `~/.local/state/kingstra/rail-layout.json`, geschreven via `settings/rail-layout.py`). Zonder eigen keuze blijft de vertrouwde volgorde staan.
- Elk railonderdeel (launcher, werkruimtes, kladblokken, uitzoomen, meldingen, systeem, updates, games, extra knoppen, Meer, systeemvak, geluid, status, klok, afsluiten, instellingen) is een los blok dat je kunt verplaatsen; "Kleine ruimte" en "Duw naar onder" mogen vaker voorkomen.
- Eigen apps en launchers (naam, icoon uit het icoonthema of een Nerd Font-teken, commando) kunnen als knop in de rail.
- Het aantal werkruimtes in rail en strook is per thema in te stellen (1–10); scrollen over de werkruimtes telt hetzelfde aantal.
- Per scherm en mode blijft alles werken zoals het was: zichtbare onderdelen, Meer, extra knoppen en automatisch verbergen liggen daar bovenop. Inschuiven achter Meer animeert nu voor elk onderdeel op dezelfde manier.
- Tweede rail aan de overkant: zet je onderdelen op de tweede rail, dan verschijnt die rechts (of links als de hoofdrail rechts staat) met hetzelfde vlak, dezelfde knoppen en animaties. Hij reserveert eigen ruimte, schuift bij automatisch verbergen mee weg, en de omlijsting, de bovenstrook, het eiland, meldingen en tooltips houden er rekening mee. Panelen uit de tweede rail groeien aan die kant uit de omlijsting.
- De rail kan per thema aan of uit, los van wat het thema zelf kiest; zo krijgen ook Paper en Mono een rail (en een tweede rail).
- Nieuwe pagina Instellingen › Bediening › Rail-indeling (`settings/RailLayoutPage.qml`): kies het thema, sleep blokjes tussen Hoofdrail, Tweede rail en Niet getoond (of gebruik de pijltjes), zet de rail per thema aan/uit, stel het aantal werkruimtes in, en voeg eigen apps toe door een geïnstalleerde app te zoeken of zelf een commando in te vullen. Alles wordt direct bewaard en de rail volgt live.
- Rechtsklik op een railknop opent Rail-indeling; ook bereikbaar via Bediening en de railkaart in Super+A. Lang indrukken doet hetzelfde, ook op de klok, de geluidstegel en de statustegel. Lang indrukken op een systeemvak-icoon opent het menu, en op de afspeelknop het volgende nummer. Achter Meer kunnen nu ook eigen apps, Uitzoomen, het systeemvak en de klok.
- Nieuwe smoketest `tests/smoke/rail-layout.sh`: controleert het opslagscript en sleept offline (qmltestrunner met kleine Quickshell-stubs) in de echte editor.

### Rail: automatisch verbergen verbergt nu echt
- Met "automatisch verbergen" (per scherm of via de mode) schuift de rail nu helemaal weg tot alleen de dunne omlijsting over is, even breed als rechts en onder. Eerder bleef er een lege railstrook met gereserveerde ruimte tussen de vensters staan.
- De gereserveerde ruimte krimpt mee: vensters krijgen de volle breedte. Bij hover op de linkerrand klapt de rail er vloeiend over de vensters heen uit en na 2,4 s zonder hover schuift hij weer weg; zolang een paneel open is blijft hij staan.
- De ingeklapte rand is 2 of 8 px, te smal voor een vinger. De invoerzone wordt dan 16 px (22 px op een aanraakscherm) zonder dat vensters die ruimte verliezen. Tikken of klikken op die rand, op de strook, op de Matte-pillen of op de tweede rail klapt de rail uit, net als hover. Een tik op de bovenrand zet het controlecentrum vast. Op een aanraakscherm blijven de transportknoppen van de muziekpil zichtbaar, en railknoppen zijn iets hoger.
- Omlijsting, bovenstrook, onderrand, meldingen en het eiland schuiven mee met de rail, dus de ronde hoeken blijven heel. Knoppen behouden hun breedte en vervagen tijdens het wegschuiven.

### Bediening: alles in één overlay (Super+A)
- Nieuwe overlay `control/ControlOverlay.qml`, geopend met Super+A of via het toetsenbordmenu, in dezelfde qs-master als de thema- en modekiezer. Drie kolommen tegelijk zichtbaar: thema (met voorbeelden) en wallpaper (miniaturen, willekeurig, grote kiezer); mode voor de hele desktop, mode per scherm via een schermkaartje, wallpaper-effect en energieprofiel; indeling van de werkruimte, kolombreedte, snap-sterkte als schuif en de rail per scherm (onderdelen, automatisch verbergen, herstellen).
- Gebruikt dezelfde helpers als Instellingen › Overzicht en › Bediening (`kingstra mode/theme/wallpaper`, `workspace-layout.py`, `werkvlak-settings.py`, `screen-profile.py`, `powerprofilesctl`); die tabbladen en de losse kiezers (Super+Ctrl+T, Super+Ctrl+M) blijven zoals ze waren.
- Het toetsenbordmenu opent nu met Super+Ctrl+Space (was Super+Alt+Space).
- Ronde vormen, glijdende markering bij keuzes en kolommen die gespreid binnenkomen; Esc of nogmaals Super+A sluit.

### Super+Tab: beide overzichten in één stijl
- Het werkruimte-overzicht en de werkvlak-kaart delen nu dezelfde onderdelen in `quickshell/overview/common/kingstra/`: `KingstraLook` (kleuren uit colors.json, letter, hoeken en tempo uit theme.json), `OverviewHeader` en `OverviewWindowCard`. Het gedrag per indeling is ongewijzigd.
- Het werkruimte-overzicht volgt nu het Kingstra-thema in plaats van vaste paarse standaardkleuren (`colorSource: "kingstra"`). Glas-glans staat uit, zodat het net zo vlak oogt als de kaart. Zet `glassMode` in `overview/config.json` aan als je de glans terug wilt.
- Vensters zien er overal hetzelfde uit: ronde hoek, live beeld (of het bewaarde plaatje), en een titel-label met app-icoon onderin. Zonder beeld krijg je het app-icoon in plaats van tekst. Hover, keuze en sleepdoel gebruiken dezelfde accentkleur, rand en overgangen. De kaart toont nu ook hover.
- Beide overzichten hebben dezelfde kop: een titel in kleine hoofdletters met een uitlegregel in een afgeronde pil. De actieve werkruimte en het zicht-kader gebruiken dezelfde accentrand.

### Werkvlak: volledig appbeeld en Super-scroll
- Transparante apps worden tijdens uitzoomen niet meer tot een strook afgeknipt. De 0.57-renderer behoudt het volledige tekengebied in plaats van het blur-tekengebied nogmaals te verkleinen.
- Snelle Super+wiel-stappen lekken niet meer door naar de webpagina onder de muis, ook niet binnen Hyprlands sneltoetsvertraging of op 100%.
- De praktijktest controleert een transparante app met één primaire buffer op aangrenzende pagina's en snelle Super-scrollreeksen naast gewoon documentscrollen.

### Werkvlak: Hyprland 0.57 en updates tijdens een sessie
- Native desktopzoom ondersteunt nu ook Hyprland 0.57.0, met de nieuwe scene-renderer en directe muisinput op aangrenzende pagina's.
- De updater bewaart een aparte pluginbuild per Hyprland-ABI. Een lopende 0.56.2-sessie behoudt zijn eigen build na de pakketupdate; de volgende sessie laadt de nieuwe 0.57-build.
- Camera-slepen en tegelresizing stoppen op 0.57 ook wanneer de releasebinding niet wordt aangeroepen, zodat een volgende app-sleepbeweging de camera niet meeneemt.
- Integratietests controleren volledige vensterbuffers buiten de huidige pagina, reset, focus, onafhankelijke verversing van monitors en slepen van getegelde en zwevende apps tussen gewone en uitgezoomde schermen.

### Werkvlak: muisfocus en zwevende vensters
- Focus volgt de muis tijdens zoomen en op andere monitors; terugkeren naar dezelfde app vereist geen klik meer.
- Alleen tijdens zoomen worden beeld én muisdetectie van zwevende vensters tot de eigen monitor beperkt. Buiten beeld doorlopende delen lekken niet naar een andere fysieke monitor. Op 100% blijft het normale zweefgedrag gelden.
- De opgeslagen zwevende/getegelde stand en geometrie per app blijven behouden; Super+Return krijgt geen geforceerde tegelstand.
- Integratietests controleren focus zonder klik, verborgen zwevende overlap op een tweede monitor, behoud van de zweefstand en herstel van normaal zweven op 100%.

### Werkvlak: afzonderlijke schermen en bediening
- Zoomen, camera slepen en zoom resetten gebruiken nu Super+Ctrl; Super+Alt+wiel scrolt horizontaal. De resetknop heeft een contrasterende accentvulling.
- Frame-updates van apps op andere fysieke schermen blijven doorlopen terwijl één werkvlak is uitgezoomd; normale overlays zoals de resetknop verversen weer.
- Nieuwe vensters (zoals Super+Return) laten zowel de werkvlakcamera als de native zoomcamera staan.
- Een app op een bezette andere pagina laten vallen voegt die naast het doelvenster toe. Alleen binnen dezelfde pagina kan een middendrop tegels verwisselen; de kaart toont het juiste splitdoel.
- Integratietests controleren een echte resetklik, doorlopende framecallbacks op een tweede output, een nieuwe app tijdens zoom en toevoegen aan een bezette pagina.

### Werkvlak: Dwindle en vaste camerabediening
- Lua-runtimefout “expected a dispatcher” bij de native zoom verholpen; de pluginactie werd binnen een sneltoets dubbel uitgevoerd/doorgegeven. Uitgezoomd slepen gebruikt nu de terugvertaalde wereldpositie voor Dwindle-splits en verwisselen.
- Super+Alt+wiel zoomt de echte desktop uit/in op de monitor onder de muis; apps blijven bedienbaar. Het wiel zoomt circa 25% per stap; de zichtbare Reset 100%-knop of Super+Alt+middelklik herstelt 100%. De updater bouwt de native renderer lokaal voor Hyprland 0.56.2; de Lua-layout blijft de indeling beheren.
- Camera slepen op het bureaublad: Super+Alt+linkermuis; de middelste muisknop is vrij. Super+wiel verschuift één hele pagina. In de kaart blijft gewoon slepen de camera bedienen.
- Pagina's gebruiken een blijvende Dwindle-splitsboom (zonder maximum per pagina), met verwisselen op het midden en splitsen aan de rand van een doelvenster. Super+rechtermuis wijzigt de verhoudingen.
- In de kaart sleept een gewone muisbeweging alleen de camera; Super+slepen verplaatst een app. Miniaturen blijven bestaan tijdens cameraupdates en bewegen direct mee. Zwevende vensters zijn zichtbaar en verplaatsbaar.
- De muis aan een zichtbare vensterrand laten komen scrolt niet meer automatisch. Scrollen kan ook lege pagina's bereiken. De bestaande Super+pijlen blijven vensters kiezen.
- Pagina's, camera en Dwindle-verhoudingen worden tijdens de sessie bewaard en bij een Hyprland-reload hersteld, ook terwijl targets één voor één terugkomen.

### Werkvlak: slepen landt waar je loslaat, kaart met miniaturen
- Super+slepen van een venster op het ruimtelijk werkvlak zette het venster altijd als laatste tegel neer en liet het beeld verschuiven. Hyprland haalt een gesleept venster even uit de layout; dat werd bij terugkomst als nieuw venster gezien. Nu komt het op de plek en tegelplek onder de muis (buiten beeld: terug naar de oude plek) en blijft de camera staan.
- In de werkvlakkaart (Super+Tab of 󰊢) sleep je een venster naar een andere plek of tussen tegels; een oplichtend vak toont waar het komt. Op een volle plek ruilt de tegel daar met de oude plek.
- De kaart toont voor vensters buiten beeld een miniatuur in plaats van alleen de titel. Hyprland levert alleen live beeld van vensters op het scherm, dus het nieuwe `werkvlak-thumb.sh` bewaart met grim een klein plaatje zodra een venster helemaal in beeld staat.
- Nieuwe tests voor neerzetten, tegelplekken en miniaturen.

### Instellingen: nieuw tabblad Overzicht
- Het eerste tabblad van Instellingen (Super+Ctrl+I) toont mode, thema, de indeling van de huidige werkruimte, scrollgedrag en wallpaper naast elkaar, allemaal direct te wijzigen. Thema's met voorbeeldafbeelding, wallpapers als miniaturen uit je wallpapermap.
- Scrollen en werkvlak zijn nu instelbaar: breedte van een nieuwe kolom op een scrollstrook, hoeveel vensters als tegels op één plek staan en hoe sterk slepen vastklikt. Bewaard in `~/.config/kingstra/werkvlak.json` en meteen toegepast via het nieuwe `werkvlak-settings.py`.
- Nieuwe smoketest `werkvlak-settings.sh`.

### Werkvlak: tegels, vrij slepen en scrollen binnen de werkruimte
- Super+wiel scrolt nu binnen de werkruimte (scrollstrook: volgende/vorige pagina; ruimtelijk: omhoog/omlaag), Super+Ctrl+wiel opzij. Super+Shift+wiel wisselt van werkruimte (was andersom).
- Super+middelmuis ingedrukt houden sleept het werkvlak vrij, ook diagonaal. Bij loslaten klikt het alleen op een plek vast als je er dichtbij bent; op een scrollstrook stapt slepen per kolom.
- Ruimtelijk werkvlak: een plek kan tot vier vensters als tegels hebben. Eén plek met vensters vult het hele scherm, net als gewone tegels. Een nieuw venster komt waar je kijkt: op een lege plek die je met scrollen of slepen hebt opgezocht, of als extra tegel. Vroeger verdween het altijd rechts in de rij.
- Ook met één venster kun je het zicht verplaatsen (dat kon pas vanaf twee).
- De camera springt niet meer weg als de muis over een venster gaat dat al grotendeels zichtbaar is.
- Super+Shift+pijl naar een plek met vensters voegt het venster als tegel toe; bij een volle plek wisselen ze.
- Scrollstrook: nieuwe kolommen zijn een volle pagina, zodat een venster op een lege pagina niet meer op half scherm opent. Super+Ctrl+, maakt een kolom smaller.
- Nieuwe railknop Uitzoomen: de werkvlakkaart op het ruimtelijk werkvlak, elders het werkruimte-overzicht.
- Nieuwe smoketest `spatial-drag.lua` voor slepen en Super+wiel.

### Systeem-widget toont de GPU
- De GPU stond alleen in de Systeem-widget in de Gaming-mode. Zodra er een meting is (nvidia-smi of sysfs) staat hij er nu altijd bij, met belasting en temperatuur.

### Sneltoetsen opgeschoond
- Op basis van Joris' aanvinklijst zijn 16 ongebruikte sneltoetsen weg: Super+H/J/K/L en Super+Shift+H/J/K/L (de pijltoetsen blijven), Super+Ctrl+pijlen (venster groter/kleiner; slepen met Super+RMB blijft), Super+Alt+T, Super+Shift+G, Super+Ctrl+Shift+G, Super+Shift+E, Super+Alt+I, Super+Alt+B, Super+Alt+N, Super+Ctrl+C, Super+A, Super+O, Super+X, Super+, en Super+Ctrl+G.
- Geen functie verdwenen: alles staat in het toetsenbordmenu (Super+Alt+Space). Nieuw daarin: vastzetten op alle werkruimtes, uit groep halen, groep vergrendelen, nmtui, Blueman, kalender, FocusTime, games en yazi. Instellingen blijft op Super+Ctrl+I.
- Toetsen die niet zijn beoordeeld (zoals parkeren en nieuwe toetsen) blijven staan.

### Apps echt sluiten in plaats van naar de tray
- Nieuwe lijst "Apps echt sluiten" in Instellingen › Sessie. Apps op de lijst stoppen helemaal zodra hun laatste venster dicht is (Super+Q of de X), in plaats van op de achtergrond in de systeemtray te blijven. ChatGPT staat er standaard op. Toevoegen gaat met een naam of met één klik op een app die nu open is; een chip aanklikken haalt hem eraf.
- Super+Shift+Q sluit het actieve venster direct echt af (het proces stopt), voor elke app.
- Shift+klik op een tray-icoon sluit die app af, in de rail, de zijbalk en de topbar.
- De watcher `app-quit.sh watch` start met de sessie; de lijst staat in `~/.config/kingstra/close-fully.list`. Nieuwe smoketest `app-quit.sh`.

### Scrollen: één toets om verder te kijken
- Super+Ctrl+Alt+links/rechts schuift nu ook op een scrollstrook één kolom, net zoals hij op het ruimtelijk werkvlak het zicht verplaatst. Op tegelende werkruimtes doet hij niets.

### Rail: Meer-knop voor minder gebruikte knoppen
- In Bediening kies je per scherm en mode welke railknoppen achter Meer staan (meldingen, systeem, updates, games, extra knoppen, afsluiten, instellingen), zoals verborgen menubalk-items op macOS. Ze schuiven weg met een korte animatie; een klik op Meer in de rail laat ze weer zien en na acht seconden schuiven ze terug.

### Wallpaper-effect bij scrollen
- Bewegen over het ruimtelijk werkvlak geeft een klein effect op de wallpaper: een zachte lichtvlek in de accentkleur glijdt tegen de beweging in en dooft weer uit, zodat het voelt alsof je over de wallpaper beweegt. Per scherm aan of uit via Bediening.
- Echte parallax kan niet met skwd-paper; de Lua-layout meldt camerabewegingen nu als Hyprland-event (`custom>>kingstra-pan`).

### Werkvlakkaart met live beelden
- De kaart van het ruimtelijk werkvlak (Super+Tab) toont nu het live beeld van elk venster, met de titel als label eronder, net als het gewone overzicht. Zonder beeld blijft de titel zichtbaar.
- Zoomen met het wiel gaat vloeiend, tegels glijden mee als het zicht verschuift, en de kaart opent met een korte uitzoombeweging. Het zichtgebied staat als kader met label boven de vensters.

### Instellingen als eigen app
- Instellingen draait nu als eigen app in een eigen proces (`SettingsApp.qml`, app-id `kingstra-settings`) in plaats van als venster binnen de bar. Hij staat als "Kingstra Instellingen" in Walker en de shell-launcher, verschijnt in het overzicht en het venstermenu als gewoon venster en werkt ook als de bar hangt of gecrasht is.
- Opent standaard zwevend en gecentreerd; Super+T tegelt hem naast een andere app en onthoudt die keuze, zoals bij elke app. Venster sluiten stopt het proces.
- Super+, , `kingstra settings [pagina]`, `kingstra-settings` en alle diepe links (thema, geluid, bediening, ...) openen dezelfde app; een tweede aanroep springt naar de pagina in het open venster. Alle pagina's, zoeken en Bediening zijn ongewijzigd.
- Nieuwe smoketest `settings-app.sh` controleert app-id, Hyprland-regel en startgedrag.

### Vensters parkeren (minimaliseren)
- Super+- parkeert het actieve venster, zoals minimaliseren naar de taakbalk. Super+Shift+- haalt het laatst geparkeerde terug, op de werkruimte waar het stond.
- De vensterlijst (Super+W) toont geparkeerde vensters onderaan; Enter of klik haalt ze terug. Elke rij heeft een parkeerknop. Ook via het toetsenbordmenu (Vensters) en `kingstra parkeer [terug|lijst]`.
- Fix: de vensterlijst kon door een jq-fout leeg blijven.

### Bediening: uitleg bij mode per scherm
- Onder de modeknoppen staat nu wat een schermmode wel en niet regelt, en welke mode de desktop als geheel heeft. De volgorde van extra railknoppen toont nette namen in plaats van interne codes.

### Fix: vastpinnen werkt op elk scherm
- Vastpinnen vanuit het controlecentrum schreef altijd naar de gedeelde lijst. Op een scherm met eigen railkeuzes (Bediening) verscheen de knop daardoor niet. Het controlecentrum weet nu op welk scherm het openstaat en pint daar vast; middelklik in de rail maakt los zonder ongevraagd eigen keuzes voor dat scherm aan te maken.

### Fix: Bediening knipperde elke paar seconden
- Het uitlezen van de werkruimte-indeling (elke twee seconden) schakelde de indelingsknoppen steeds even uit, waardoor ze knipperden. Uitlezen en toepassen zijn nu gescheiden.
- De knoppen op Bediening krijgen dezelfde zachte kleur-, druk- en vervaagovergangen als de rest van Instellingen.

### Fix: Ruimtelijk werkvlak gaf altijd een foutmelding
- De controle of de ruimtelijke layout geladen is vroeg het antwoord op via `hyprctl eval`. Dat antwoordt in Hyprland 0.56 altijd alleen `ok`, nooit de waarde, dus de keuze werd steeds geweigerd. De controle gebruikt nu `hyprctl repl`, en een onleesbaar antwoord laat Hyprland zelf de indeling bevestigen.
- De foutmelding zegt nu wat er nodig is: Hyprland 0.56 of nieuwer en een herladen config.

### Opruimen: SwayNC-resten
- Per ongeluk meegecommitte SwayNC-kleurbestanden en de back-up van de Matugen-migratie zijn weg uit de repo en worden voortaan genegeerd. SwayNC wordt al sinds het eiland niet meer gebruikt.

### Herstel leesbaarheid Bediening
- De nieuwe Bediening-pagina verwijst expliciet naar Kingstra-kleuren. De naam palette botste met Qt's eigen palette-eigenschap, met zwarte tekst en witte of zwarte knoppen als gevolg.
- Een Qt-rendertest reproduceert die fout en controleert daarna de echte pagina met donkere en lichte kleuren, inclusief geselecteerde en niet-geselecteerde bediening.

### Shell start weer na update
- Het eiland gebruikte een eigen property `right`, een vaste (FINAL) eigenschap van elk Qt-item. Qt weigerde daardoor het eiland en via de shell-surface de hele bar; na `kingstra update` bleef het scherm leeg. Hersteld door de naam te wijzigen (96ec636).
- Nieuwe smoketest `qml-final-properties.sh` vangt deze fout voortaan voordat hij op main komt.

### Muziekspeler met materiaal en traagheid
- De desktopspeler krijgt een vaste plint, fijnere groeven en een plaat die op gang komt en rustig uitloopt bij pauze. De toonarm en plint draaien niet mee.
- Organic gebruikt een warme houtachtige plint, Paper een getekende omlijsting, Neon een compacte disc zonder toonarm en Mono een rustige hifi-uitvoering. De bestaande afspeelknoppen blijven gelijk.
- Bediening biedt per scherm en mode: volg thema, altijd vinyl of alleen hoes.

### GPU in Systeem
- Het systeemtabblad toont beschikbare GPU-belasting, temperatuur en VRAM per apparaat. Niet meetbare waarden heten Niet beschikbaar, geen fictieve 0%.
- Eén gedeelde meetbron voor alle schermen; pollen gebeurt alleen wanneer een systeemtabblad zichtbaar is. Een gesuspendeerde GPU wordt niet voor een meting wakker gemaakt.

### Bediening als startpagina
- Instellingen opent op Bediening: kies een fysieke monitor en wijzig mode, indeling van de werkruimte, zichtbare railonderdelen, extra knoppen en muziekzichtbaarheid.
- Railkeuzes worden voor de gekozen mode op het gekozen scherm bewaard. Extra knoppen kunnen omhoog/omlaag worden gezet; de mode-indeling is terug te zetten.
- Thema, wallpaper-picker en sneltoetsen zijn van hieruit bereikbaar. Een tandwiel in het controlecentrum en `kingstra bediening` openen dezelfde pagina.

### Mode en muziek per scherm
- Schermprofielen bewaren mode en railkeuzes per fysieke monitor, met aparte aanpassingen per mode. Een modewissel raakt geen globale energie-, thema- of meldingsinstellingen.
- De now-playing-pill kiest standaard één stabiel mediascherm in plaats van alle schermen of het steeds wisselende focusscherm. Zichtbaarheid en desktopmedia zijn per scherm instelbaar via Bediening.
- Schermen met een betrouwbare serienummeridentiteit herkennen hun profiel ook na opnieuw aansluiten. Zonder serienummer wordt de connector gebruikt om identieke displays uit elkaar te houden.

### Kaart van het ruimtelijke werkvlak
- Super+Tab toont op ruimtelijke werkruimtes een kaart van alle vensters en het zichtgebied. Sleep in beide richtingen, vergroot/verklein de kaart met het wiel en kies een venster om terug te keren.
- De kaart gebruikt venstertitels en geometrie; zij claimt geen live videopreviews of compositorzoom. Gewone werkruimtes houden het bestaande overzicht.

### Ruimtelijk werkvlak
- Super+Z biedt Ruimtelijk: vensters kunnen boven, onder en naast elkaar staan. De bestaande indeling blijft standaard behouden.
- Super+pijlen kiest een venster; Super+Shift+pijlen verplaatst het; Super+Ctrl+Alt+pijlen verplaatst het zicht. Super+drievingerveeg verwerkt beide assen tegelijk waar live Lua-gebaren ondersteund worden.
- Eén venster vult het werkgebied. Scroll-/kolombreedteacties controleren de werkelijke layout en doen niets wanneer scrollen uitstaat of de werkruimte leeg is.
- Lay-outkeuzes worden pas opgeslagen nadat Hyprland de wijziging bevestigt. Basis: Hyprscroll2D (MIT), met eigen Kingstra-integratie en tests.

### Rustige muziekstatus
- De animatie in de now-playing-pill gebruikt een vaste tekenruimte. Alleen de streepjes schalen; titel en pill veranderen daardoor niet meer mee van hoogte.

### Tablet mode: smoother
- Rotating keeps the screen's current resolution and refresh rate instead of asking for "preferred", so the panel no longer needs a full modeset (no black flash or resolution jump).
- Repeated hinge events no longer rotate again when the screen already has the right orientation; a short message in the corner says when tablet mode switches on or off.

### Zen mode
- Super+Alt+Z (or `kingstra zen`, or Modus › Zen in the keyboard menu) hides the bar and rail until you touch the edge, turns on Niet storen, removes the desktop widgets and dims windows without focus. Switching it off restores exactly what was there before.

### Login screen (SDDM)
- The Kingstra SDDM theme now matches the lock screen: the same 140 px clock with separate hours and minutes and a dimmed colon, the same date line, the same shrink-and-fade when you start typing, and the same 48 px glass pills at the bottom (keyboard layout, session, restart, power off) with hover growth.
- `kingstra update` copies the theme to `/usr/share/sddm/themes/kingstra` as before.

### Session: resume apps
- Like macOS and Windows, apps come back after logging in, each on the workspace where it was. The session starter saves the open apps every two minutes to `~/.local/state/kingstra/session.json` (command line, workspace, class; Flatpak apps restart via `flatpak run`) and restores them a few seconds after login.
- Apps that are already running (autostart) are not started twice; a snapshot older than seven days is ignored; an empty snapshot (for example while shutting down) never overwrites a good one.
- `kingstra sessie` shows what is saved; `kingstra sessie aan|uit|bewaar|herstel` switches it or saves and restores right away.

### Lock screen: glance
- Under the clock the lock screen now shows the next appointment (today or tomorrow), the track that plays or is paused with album art and working buttons, and one pill per app with the number of waiting notifications. Never the content: the shell writes only app names and counts to `$XDG_RUNTIME_DIR/kingstra-notification-summary.json`.
- Everything fades away with the clock as soon as you start typing.

### Windows: snap layouts, scrolling and scratchpad
- Super+Z opens a snap picker, like Snap Layouts in Windows 11 and KDE's tiles: seven layouts for the current workspace (Tegels, 50 | 50, 70 | 30, Midden groot, Drie kolommen, Scrollen, Eén tegelijk). Click a zone to put the active window there; the big zone makes it the main window. Keys 1-7, arrows and Enter work too.
- Every layout is a real Hyprland layout (dwindle, master, scrolling, monocle), so windows stay tiled. The choice per workspace is saved in `~/.local/state/kingstra/workspace-layouts.json` and comes back after a restart.
- Scrolling columns like niri: Super+Alt+S switches the current workspace to a scrolling strip and back. Super+Shift+wheel moves one column, Super+Ctrl+, and . make the column narrower or wider.
- Any window can become a scratchpad: Super+Shift+` sends the active window to the "kladblok" (floating, centered, 70% × 65%) or brings it back; Super+` shows or hides it. Spotify and Discord keep their own.
- Window groups (Super+G) get a tab bar of rounded pills in the theme's colors instead of thin stripes.
- New commands: `kingstra indeling [naam|scroll|kies]` and `kingstra kladblok [stuur]`; the keyboard menu has a Vensters submenu.
- Three-finger swipe down opens the control center, up opens the overview (needs a Hyprland version with Lua gesture functions; older versions skip it).
- Fix: `hypr-dispatch.sh setfloating` now sets floating instead of toggling it.

### Shell: Kingstra island
- One place for short feedback, like Dynamic Island and Live Activities on macOS: a pill grows out of the middle of the bar (with hollow corners into the bar edge) and shrinks back.
- Volume, microphone and brightness keys now run `hypr/scripts/osd.sh`, which changes the value itself (wpctl, brightnessctl) and shows it in the island. With the island's OSD off, or the shell not running, swayosd takes over as before.
- New notifications appear in the island instead of the cards at the top right; more waiting shows as `+2`. Left-click opens, right-click dismisses, middle-click skips. Critical notifications stay until clicked.
- Live activities: the playing track with album art and moving equalizer bars (click to expand with controls), plus dots when the microphone (orange), camera (green) or a screen recording (red) is in use.
- `kingstra eiland [osd|meldingen|live] aan|uit` switches parts off; `kingstra eiland meldingen uit` brings back the old notification cards. Stored in `~/.local/state/kingstra/island.json`.

### Shell: desktop widgets
- A large clock with the date and, when something plays or is paused, a media card sit on the wallpaper (above the wallpaper, below windows), in the theme's fonts and colors. Click the clock for the agenda.
- `kingstra widgets aan|uit|klok <plek>|media aan|uit` and the keyboard menu (Uiterlijk › Bureaubladwidgets) switch them and move the clock (linksboven, rechtsboven, midden, linksonder, rechtsonder).

### Shell: control center edit mode
- The pencil in the control center header switches to edit mode, like DMS and Windows 11: move pills left or right, make them wide or narrow, hide or show them. Saved in `~/.local/state/kingstra/control-center.json`; hidden pills stay reachable in edit mode.

### Shell: pinned rail modules
- Right-click a pill in the control center (Wi-Fi, Bluetooth, Niet storen, Energie) or the media card to pin it to the rail as a mini tile, like modules in the macOS menu bar. One click toggles it there; middle-click unpins. Stored in `~/.local/state/kingstra/rail-pins`.

### Shell: keyboard menu
- Super+Alt+Space (or `kingstra menu`) opens one keyboard menu for everything, like Omarchy's: apps, appearance (theme, wallpaper), mode, quick toggles, screens, capture, system (update, doctor, restore point, restart) and session. Arrows or 1-9 choose, Enter or → opens, ← goes back, typing filters.

### Shell: notifications
- The control center groups notifications per app, newest app first; the cross on an app's row clears that app.
- Notifications that support it (chat apps) get an answer field in the notifications panel; Enter sends the reply.

### Shell: launcher prefixes
- The launcher understands a first character, like Caelestia and DMS: `=` calculator (Enter copies), `>` shell command (terminal or background), `:` emoji search (Enter copies, Dutch words like `:hart` work), `/` jump to a setting, `?` search DuckDuckGo, Arch Wiki or Wikipedia, `@` switch to an open window.
- An empty launcher shows the prefixes as chips; click one to start.
- The setting index now lives in `settings/SettingIndex.js`, shared by the settings app and the launcher; `open settings thema/fonts` also picks the theme-editor tab.

### Shell: control center
- The panel that grows from the top edge is now a control center (Super+A, or click the status tile in the rail): quick toggles, volume and brightness, time, month and next appointment, system load, media, notifications and screen time in one place.
- Toggles work like GNOME's quick settings: click to switch, the arrow expands the pill in place (Wi-Fi networks, Bluetooth devices, power profiles) with a link to the full panel.
- Notifications live in the control center: click runs the app's action, the cross dismisses, "Wis alles" clears; the arrow still opens the full notifications panel.
- Opened by hover on the top edge it closes when you move away; opened by click or Super+A, or once you click inside, it stays open until Esc or a click outside.
- The old Snelle instellingen panel stays available through `qs_manager.sh toggle quicksettings`; `kingstra quick` now opens the control center.

### Shell: settings as a real app
- Settings opens as its own floating window instead of a drawer beside the rail: move it, tile it next to an app, open it on any screen, and it stays open when you click elsewhere. Super+, (new) and Super+Ctrl+I toggle it.
- Search finds individual settings (blur, scroll speed, idle lock, ...) and jumps to the right page and theme-editor tab.
- Deep links: `kingstra settings <page>` or `qs_manager.sh open settings <page>` (thema, bar, sneltoetsen, invoer, beeldschermen, netwerk, geluid, tijd, sessie, updates, geavanceerd, over). The launcher's Thema action opens the Thema page.

### Safety net
- Every update first makes a restore point: a local git tag of the dotfiles and, on btrfs with snapper, a system snapshot (`kingstra-snapshot`).
- `kingstra-rollback` puts the dotfiles back to the last restore point and holds them there until `kingstra-rollback --release`.
- One-time migrations in `installer/migrations/` replace cleanup that ran on every update.
- `kingstra-doctor` checks the installation (programs, links, Lua, colors, Quickshell, services, disk, .pacnew) and says how to fix problems.
- The install marker records the installed version.
- Your own edits to tracked files are set aside during an update and put back; on a clash the dotfiles stay on the old version.

### Ease of use
- `kingstra` command: theme, mode, wallpaper, update, doctor, snapshot, rollback, refresh, restart, settings, keys, version.
- `kingstra refresh <part>` puts one config back to the repo default, with a backup first.
- `config/hypr/lua/user.lua` for personal binds, rules and settings: not tracked, loads last, errors are caught.

- `kingstra-shell-watch` restarts the bar, popups or overview after a crash (at most 3 times per 10 minutes, then a notification instead of a restart loop).
- The update badge stays off while the dotfiles are held after a rollback.
- A one-time welcome after a fresh install: the five key shortcuts and the shortcut overview (`kingstra welcome` shows it again).

### Simpler
- SwayNC leftovers removed (config, color template, theme CSS, stop calls); migrations stop it and clean the Matugen config once.
- One launcher: the search buttons open the Quickshell launcher; Walker and Elephant no longer run as background services.
- The old music and volume popups (about 2,900 lines) are gone; every route already opened Sound & media.
- `installer/profiles/` replaced by `installer/overrides.example.conf`; `~/.config/kingstra/overrides.conf` is read on every install and update.

### Styling
- Opening animations of Battery, Focus time, Monitors and Settings shortened from 1–1.8 s to about half a second, without the springy overshoot; they now follow the animation speed setting.
- Motion profiles "snappy" (neon) and "calm" (paper) now actually change the tempo.
- Rail in three groups: navigation on top (launcher, workspaces), notifications and status in the middle, system at the bottom with the clock.
- Status strip: the clock in the middle opens the calendar; the separate Agenda button is gone.
- The updates button only shows when there are updates.
- A panel that fails to load shows a clear message with `kingstra doctor` instead of a placeholder.
- Panels and popups use the theme's mono font (`ThemeConfig.textFont`, ~430 places) instead of a fixed font name, with JetBrains Mono as fallback when the theme font is not installed. Nerd icons use `ThemeConfig.iconFont`.
- About 450 hover and state animations in panels follow the theme's motion speed (`ThemeConfig.duration`), like the rail already did.
- `ttf-ibm-plex` is installed for the paper theme.
- Battery and network popups use the theme text color for their glass overlays instead of fixed white, so they show up on the light paper theme too.

## 2026.10.0 — 2026-10-27

First versioned release. Highlights since the Lua migration:

### Shell
- Quick settings, status tile, system tray and a richer dashboard (Overview and System tabs).
- Sound & media: volume panel and music popup merged into one audio panel, with equalizer presets.
- Notifications: pop-ups next to the rail, a counter on the rail, grouping per app, do-not-disturb.
- Agenda: compact panel with local events and hourly weather.
- Settings: eight Dutch tabs with a search field.
- Focus and Monitors moved out of the rail to the dashboard and Quick settings.
- Workspace overview: one screen, fixed grid, fade in and out, close with the mouse.
- Removed: mail panel, the Today tab, the Stewart overlay, unused alternative network and battery popups.

### Windows
- Floating apps remember their size and position per app; `Super + T` remembers floating per app.
- Floating windows get a subtle border.

### Hardware
- Logitech M720 thumb button: drag windows, double-click for the overview; keeps working after restart, sleep and reconnect.

### Installer and updates
- Compact installer and updater view with a fixed header and progress bar.
- Package overview with weekly cache cleanup; loose files no longer block a dotfiles update.
- CI: smoke tests, ShellCheck and qmllint on every push.

### Lockscreen
- Typed password characters are hidden by default.

### Docs
- Old planning documents for the six previous themes moved to `docs/archief/`.
