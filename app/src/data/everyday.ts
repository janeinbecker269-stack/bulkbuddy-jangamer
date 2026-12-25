/** Alltagsnamen, Suchwörter und Portionen für häufige Lebensmittel.
 *
 *  Die Nährwerte stehen NICHT hier, sondern kommen über den Code aus dem BLS.
 *  Die Portionsgewichte sind eigene, gerundete Richtwerte. Wiegen ist immer genauer.
 *  Zeile: Code | Name | Suchwörter (mit Komma) | Portionen (Bezeichnung=Gramm)
 */
const rows = `
C133000|Haferflocken|oats, porridge, hafer|1 EL=10;1 Tasse=90
C133032|Haferflocken, gekocht|porridge|1 Portion=250
C538000|Müsli mit Trockenfrüchten|muesli, früchtemüsli|1 Portion=60
C514200|Knuspermüsli|crunchy, granola|1 Portion=60
C515400|Cornflakes||1 Portion=40
C352000|Reis, roh (trocken)|basmati, jasmin|1 Portion=75
C352032|Reis, gekocht|basmati, jasmin|1 Portion=200
C351032|Naturreis, gekocht|vollkornreis|1 Portion=200
E401000|Nudeln, roh (trocken)|pasta, spaghetti, penne|1 Portion=100
E401032|Nudeln, gekocht|pasta, spaghetti, penne|1 Portion=250
E510000|Vollkornnudeln, roh (trocken)|pasta, spaghetti|1 Portion=100
E500032|Vollkornnudeln, gekocht|pasta, spaghetti|1 Portion=250
K110132|Kartoffeln, gekocht|salzkartoffeln|1 mittelgroße=100
K420162|Süßkartoffel, gebacken|batate, ofen|1 mittelgroße=180
X654042|Pommes|pommes frites, fritten|1 Portion=150
C119232|Couscous, gekocht||1 Portion=200
C119132|Bulgur, gekocht||1 Portion=200
B101000|Vollkornbrot|brot|1 Scheibe=50
B251000|Mischbrot|brot, graubrot|1 Scheibe=50
B881100|Eiweißbrot|proteinbrot, brot|1 Scheibe=50
B314000|Toastbrot|toast, buttertoast, weißbrot|1 Scheibe=25
B111200|Vollkorntoast|toast, brot|1 Scheibe=25
B511000|Brötchen|semmel, weizenbrötchen|1 Stück=60
B401000|Vollkornbrötchen|semmel|1 Stück=65
B781200|Baguette||1 Stück (10 cm)=50
B783012|Wrap (Weizentortilla)|tortilla, wraps|1 Stück=60
B723000|Laugengebäck|breze, brezel, brezn, laugenstange|1 Stück=80
D771600|Croissant||1 Stück=60
C532700|Reiswaffeln||1 Stück=8
M111300|Vollmilch 3,5 %|milch, vollmilch|1 Glas (200 ml)=205
M111200|Fettarme Milch 1,5 %|milch|1 Glas (200 ml)=205
H841100|Sojadrink, ungesüßt|sojamilch|1 Glas (200 ml)=205
C660000|Haferdrink, ungesüßt|hafermilch, oatly|1 Glas (200 ml)=205
M713100|Magerquark|quark, speisequark|1 EL=30;1 Packung=250;1 große Packung=500
M713300|Quark 20 %|speisequark, halbfett|1 EL=30;1 Packung=250
M713500|Quark 40 %|speisequark, sahnequark|1 EL=30;1 Packung=250
M710100|Skyr||1 Becher=150;1 großer Becher=450
M141300|Joghurt 3,5 %|naturjoghurt|1 Becher=150;1 großer Becher=500
M141200|Joghurt 1,5 %|naturjoghurt, fettarm|1 Becher=150;1 großer Becher=500
M141500|Sahnejoghurt 10 %|griechischer joghurt, griechische art|1 Becher=150
M711300|Hüttenkäse|körniger frischkäse, cottage cheese|1 Becher=200
M711100|Hüttenkäse, fettarm|körniger frischkäse, cottage cheese|1 Becher=200
M402600|Gouda|käse, schnittkäse|1 Scheibe=30
M304600|Emmentaler|käse|1 Scheibe=30
M032100|Mozzarella|käse|1 Kugel=125
M0A1000|Mozzarella light|käse|1 Kugel=125
M012200|Feta|schafskäse, hirtenkäse|1/2 Packung=100
M306400|Parmesan|käse, hartkäse|1 EL gerieben=10
M602600|Camembert|käse, weichkäse|1/4 Stück=30
M173800|Schlagsahne|sahne, rahm|1 Becher=200;1 EL=10
Q630000|Butter|süßrahmbutter|1 TL=5;1 EL=12
E111100|Ei, roh|eier, hühnerei|1 Stück (M)=55
E111132|Ei, gekocht|eier, hühnerei, frühstücksei|1 Stück (M)=55
Y720143|Rührei|eier|aus 2 Eiern=120
E113100|Eiklar|eiweiß, egg white|von 1 Ei=33
V416100|Hähnchenbrust, roh|hühnchen, huhn, chicken, hähnchenbrustfilet|1 Filet=180
V416182|Hähnchenbrust, gebraten|hühnchen, huhn, chicken, hähnchenbrustfilet|1 Filet=140
V486100|Putenbrust, roh|pute, truthahn|1 Portion=180
V486172|Putenbrust, gebraten|pute, truthahn, gegrillt|1 Portion=140
W561000|Putenbrust, Aufschnitt|pute, wurst|1 Scheibe=15
U010100|Rinderhack, roh|hackfleisch, rinderhackfleisch|1 Portion=125
U010132|Rinderhack, gegart|hackfleisch, rinderhackfleisch|1 Portion=100
Y134022|Rindersteak, gebraten|rumpsteak, steak|1 Stück=180
Y332212|Schweineschnitzel natur, gebraten|schnitzel|1 Stück=130
Y332132|Schweineschnitzel, paniert|schnitzel, wiener art|1 Stück=160
W424000|Kochschinken|schinken|1 Scheibe=20
W140000|Salami|wurst|1 Scheibe=7
T410100|Lachs, roh|fisch|1 Filet=125
T410072|Lachs, gebraten|fisch, gegrillt|1 Filet=110
T121902|Thunfisch im eigenen Saft (Dose)|fisch, tuna|1 Dose abgetropft=130
T121702|Thunfisch in Öl (Dose)|fisch, tuna|1 Dose abgetropft=130
T207172|Seelachs, gebraten|fisch, köhler, gegrillt|1 Filet=130
H861000|Tofu||1/2 Block=100;1 Block=200
H861062|Tofu, gebacken|gebraten|1/2 Block=90
C558000|Seitan||1 Portion=100
H011000|Sojaproteinisolat|proteinpulver, eiweißpulver, soja protein|1 Messlöffel=30
H730132|Linsen, gekocht|linse|1 Portion=200
G770432|Kichererbsen, gekocht|kichererbse|1 Portion=150
H742902|Kidneybohnen (Dose)|kidneybohne, bohnen|1 Dose abgetropft=250
H960000|Hummus|kichererbsenmus|1 EL=25
H110800|Erdnussmus|erdnussbutter, peanut butter|1 TL=8;1 EL=20
H880200|Erdnussbutter|peanut butter, erdnusscreme|1 TL=8;1 EL=20
H212800|Mandelmus||1 TL=8;1 EL=20
H110600|Erdnüsse, geröstet|erdnuss, nüsse|1 Handvoll=30
H110700|Erdnüsse, gesalzen|erdnuss, nüsse|1 Handvoll=30
H210100|Mandeln|mandel, nüsse|1 Handvoll=30
H120100|Walnüsse|walnuss, nüsse|1 Handvoll=30
H170100|Cashews|cashewkerne, nüsse|1 Handvoll=30
H130100|Haselnüsse|haselnuss, nüsse|1 Handvoll=30
H810000|Studentenfutter|nussmischung, nüsse|1 Handvoll=30
H430100|Sonnenblumenkerne|kerne|1 EL=10
H310100|Kürbiskerne|kerne|1 EL=10
H410400|Leinsamen, geschrotet||1 EL=10
H480100|Chiasamen|chia|1 EL=12
Q120000|Olivenöl|öl|1 TL=4;1 EL=10
Q180000|Rapsöl|öl|1 TL=4;1 EL=10
Q160000|Leinöl|öl|1 TL=4;1 EL=10
F503100|Banane||1 Stück (ohne Schale)=120
F110100|Apfel||1 Stück=150
F130100|Birne||1 Stück=150
F603100|Orange|apfelsine|1 Stück=150
F514100|Kiwi||1 Stück=75
F301100|Erdbeeren|erdbeere, beeren|1 Handvoll=100
F302100|Himbeeren|himbeere, beeren|1 Handvoll=80
F304100|Heidelbeeren|blaubeeren, heidelbeere, beeren|1 Handvoll=80
F310100|Weintrauben|trauben|1 Handvoll=100
F516100|Mango||1/2 Stück=150
F501100|Ananas||1 Scheibe=80
F502100|Avocado||1/2 Stück=75
F504400|Datteln, getrocknet|dattel|1 Stück=8
G312132|Brokkoli, gekocht|broccoli, gemüse|1 Portion=150
G561100|Tomate|tomaten, gemüse|1 Stück=80
R161200|Passierte Tomaten|tomatensauce, passata|1/2 Packung=250
G520100|Gurke|salatgurke, gemüse|1/2 Stück=200
G543100|Paprika, rot|gemüse|1 Stück=150
G620100|Karotte|möhre, karotten, gemüse|1 Stück=70
G210132|Spinat, gekocht|gemüse|1 Portion=150
S120000|Honig||1 TL=8;1 EL=20
S151100|Ahornsirup||1 TL=7;1 EL=20
S132000|Marmelade|konfitüre|1 TL=10;1 EL=20
S145000|Nuss-Nougat-Creme|nutella, schokocreme|1 TL=10;1 EL=20
S713000|Kakaopulver, ungesüßt|backkakao, kakao|1 TL=3;1 EL=8
S111000|Zucker|haushaltszucker|1 TL=5;1 EL=15
S115100|Traubenzucker|dextrose, glukose|1 EL=10
S539900|Vollmilchschokolade|schokolade|1 Riegel=17;1 Tafel=100
S560000|Zartbitterschokolade|schokolade, dunkle|1 Riegel=17;1 Tafel=100
S361000|Gummibärchen|fruchtgummi, haribo|1 Handvoll=40
F603600|Orangensaft|osaft, saft|1 Glas (200 ml)=205
F110600|Apfelsaft|saft|1 Glas (200 ml)=205
F310600|Traubensaft|saft|1 Glas (200 ml)=210
N330000|Cola|softdrink|1 Dose (330 ml)=340
N410100|Kaffee, schwarz||1 Tasse=150
Y921162|Döner mit Geflügel|döner kebab, kebap|1 Stück=350
Y921062|Döner mit Kalb/Rind|döner kebab, kebap|1 Stück=350
X730033|Lasagne||1 Portion=350
X469753|Chili con Carne||1 Teller=350
X810033|Milchreis||1 Portion=250
R141100|Ketchup||1 EL=17
Q991000|Mayonnaise|mayo|1 EL=15
`

export interface Everyday {
  code: string
  name: string
  aliases: string[]
  portions: { label: string; grams: number }[]
}

export const everyday: Everyday[] = rows
  .trim()
  .split('\n')
  .map((row) => {
    const [code = '', name = '', aliases = '', portions = ''] = row.split('|')
    return {
      code,
      name,
      aliases: aliases.split(',').map((a) => a.trim()).filter(Boolean),
      portions: portions.split(';').filter(Boolean).map((p) => {
        const [label = '', grams = ''] = p.split('=')
        return { label, grams: Number(grams) }
      }),
    }
  })
