// Grundfunktionen einmal komplett: Ziel, Eintragen, Barcode mit simulierter Kamera, Gewicht, Backup, Offline-Start.
// Alle Browser-Tests brauchen vorher `npm run build` und Playwright mit Chromium. Aufruf: node tests/browser/walkthrough.cjs
const fs=require('fs')
require('./setup.cjs').run(async({page:p,context:cx,ok,btn,shot,url,dir:S,server:srv,fits})=>{
let offMode='ok';await cx.route('https://world.openfoodfacts.org/**',r=>offMode==='ok'?r.fulfill({status:200,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:fs.readFileSync(__dirname+'/product.json','utf8')}):offMode==='404'?r.fulfill({status:404,headers:{'access-control-allow-origin':'*'},body:'{}'}):r.abort())
await p.goto(url);await p.getByText('Wie viel musst du essen?').waitFor();await shot('01-start')
ok(await btn('Ziel berechnen').isDisabled(),'Knopf gesperrt ohne Angaben')
await p.getByLabel('Geburtsjahr').fill('2015');await p.getByLabel('Geburtsjahr').blur();ok(await p.getByText('Bitte eine Zahl von').isVisible(),'Minderjährig wird abgelehnt')
await p.getByLabel('Geburtsjahr').fill('2008');await p.getByLabel('Größe').fill('180');await p.getByLabel('Gewicht',{exact:true}).fill('70,5');await btn('Ziel berechnen').click()
await p.getByText('Dein Tagesziel').waitFor();await shot('02-ziel');const kcal=await p.getByLabel('Kalorien').inputValue();ok(+kcal>2900&&+kcal<3050,'Ziel plausibel: '+kcal)
await btn('Los geht’s').click();await p.getByText('kcal übrig').waitFor();await shot('03-leer')
// Eintragen über Suche
await btn('Frühstück: Lebensmittel hinzufügen').click();await p.getByLabel('Lebensmittel suchen').fill('haferfl');await shot('04-suche');await btn(/^Haferflocken 348/).click()
await p.getByRole('textbox',{name:'Menge'}).fill('80');await shot('05-menge');ok(await p.getByText('278 kcal').isVisible(),'80 g Haferflocken = 278 kcal');await btn('Eintragen').click()
await btn('Mittagessen: Lebensmittel hinzufügen').click();await p.getByLabel('Lebensmittel suchen').fill('banane');await btn(/^Banane 79/).click();ok(await p.getByRole('textbox',{name:'Menge'}).inputValue()==='120','Portion vorausgefüllt');await btn('Eintragen').click()
ok(await p.getByText('373 von').isVisible(),'Tagessumme 278,4 + 94,8 = 373');await p.waitForTimeout(3300);await shot('06-heute')
// ändern + löschen + rückgängig
await btn(/^Mittagessen .*kcal/).click();await btn(/^Banane 120/).click();await p.getByRole('textbox',{name:'Menge'}).fill('240');await btn('Speichern').click();ok(await p.getByText('468 von').isVisible(),'Ändern rechnet neu')
await btn(/^Banane 240/).click();await btn('Eintrag löschen').click();ok(await p.getByText('278 von').isVisible(),'Löschen');await btn('Rückgängig').click();ok(await p.getByText('468 von').isVisible(),'Rückgängig')
// Vorschläge
await btn('Was fehlt mir noch?').click();await p.getByText('Heute fehlen dir noch').waitFor();await shot('07-vorschlag');await p.getByRole('button',{name:'Shake',exact:true}).click();ok(await p.locator('.idea').count()>=1,'Shake-Filter');await p.locator('.idea button').first().click();await p.getByText('kcal übrig').waitFor();ok(!(await p.getByText('468 von').isVisible()),'Vorschlag eingetragen');await shot('08-nach-vorschlag')
// eigenes Lebensmittel
await btn('Snacks: Lebensmittel hinzufügen').click();ok(await p.getByText('Zuletzt gegessen').isVisible(),'Zuletzt gegessen');await p.getByLabel('Lebensmittel suchen').fill('whey');ok(await p.getByText('Nichts zu „whey“').isVisible(),'Leere Suche erklärt');await btn('Eigenes').click()
for(const [l,v] of [['Kalorien','1600'],['Protein','75'],['Kohlenhydrate','7'],['Fett','6']]) {await p.getByRole('textbox',{name:l,exact:true}).fill(v)} ok(await btn('Speichern und Menge').isDisabled(),'1600 kcal/100 g abgelehnt');await p.getByRole('textbox',{name:'Kalorien',exact:true}).fill('700');ok(await p.getByRole('alert').isVisible(),'Unplausible Werte: Warnung');await p.getByRole('textbox',{name:'Kalorien',exact:true}).fill('380');await shot('09-eigenes');await btn('Speichern und Menge').click();await p.getByRole('textbox',{name:'Menge'}).fill('30');await btn('Eintragen').click();await btn(/^Snacks .*kcal/).click();await btn(/^whey 30 g/).waitFor()
// Scanner
await btn('Snacks: Lebensmittel hinzufügen').click();await btn('Barcode').click();await p.getByText('Werte prüfen').waitFor({timeout:15000});await shot('10-scan');ok(await p.getByLabel('Name').inputValue()!=='' && await p.getByRole('textbox',{name:'Kalorien',exact:true}).inputValue()==='539','Kamera erkennt Barcode, Werte vorausgefüllt: '+await p.getByLabel('Name').inputValue());await btn('Speichern und Menge').click();await p.getByRole('textbox',{name:'Menge'}).fill('20');await btn('Eintragen').click()
offMode='down';await btn('Snacks: Lebensmittel hinzufügen').click();await btn('Barcode').click();await p.getByRole('textbox',{name:'Menge'}).waitFor({timeout:15000});ok(true,'Zweiter Scan ohne Internet: bekannt');await btn('Schließen').click()
const cam=await p.evaluate(()=>document.querySelectorAll('video').length);ok(cam===0,'Kamera nach Schließen aus')
// Gewicht
await btn('Gewicht').click();await shot('11-gewicht-leer')
// Backup
await btn('Profil').click();await shot('12-profil');await btn(/^Backup/).click();const [dl]=await Promise.all([p.waitForEvent('download'),btn('Backup sichern').click()]).catch(e=>[null]);if(dl){await dl.saveAs(S+'/backup.json');const j=JSON.parse(fs.readFileSync(S+'/backup.json'));ok(j.entries.length>=5&&j.ownFoods.length===2,'Backup: '+j.entries.length+' Einträge')}else ok(false,'Backup-Download')
// 60 Tage Gewicht via Backup einspielen
const j=JSON.parse(fs.readFileSync(S+'/backup.json'));const day=(n)=>{const d=new Date();d.setDate(d.getDate()-n);return new Intl.DateTimeFormat('sv').format(d)};j.weights=[];for(let i=70;i>=0;i--)if(i%7!==3)j.weights.push({date:day(i),kg:Math.round((70+(70-i)*0.04+Math.sin(i*2.3)*0.5)*10)/10});fs.writeFileSync(S+'/b2.json',JSON.stringify(j))
await p.getByLabel('Backup-Datei').setInputFiles(S+'/b2.json');await p.getByText('Es ersetzt alles').waitFor();await btn('Ersetzen').click();await btn('Gewicht').click();await p.getByText('Tempo pro Woche').waitFor();await shot('13-gewicht');const bx=await p.locator('.plot').boundingBox();await p.touchscreen.tap(bx.x+bx.width*0.5,bx.y+80);ok(await p.locator('.tip').isVisible(),'Diagramm: Antippen zeigt Wert');await shot('14-tooltip')
await btn('Profil').click();await btn(/^Backup/).click();fs.writeFileSync(S+'/bad.json','{"version":1}');await p.getByLabel('Backup-Datei').setInputFiles(S+'/bad.json');await p.getByRole('alert').waitFor();ok((await p.getByRole('alert').innerText()).includes('beschädigt')&&!(await p.getByText('Es ersetzt alles').isVisible()),'Kaputtes Backup abgelehnt')
await btn('Schließen').click();await btn('Quellen und Datenschutz').click();await shot('15-quellen');await btn('Schließen').click()
// Neustart + offline
await p.waitForTimeout(800);await cx.setOffline(true);srv.close();srv.closeAllConnections();await p.reload();await p.getByText('kcal übrig').or(p.getByText('kcal über Ziel')).waitFor();ok(true,'Startet offline mit allen Daten');await btn(/^Snacks .*kcal/).click();ok(await btn(/^whey 30 g/).isVisible(),'Einträge nach Neustart da')
// Überlauf bei kleinem Handy + große Schrift
for(const x of ['Heute','Training','Gewicht','Profil']){await btn(x,{exact:true}).click();await fits(x)}ok(true,'Breitenprüfung 320/390 fertig');await p.setViewportSize({width:320,height:640});await btn('Heute',{exact:true}).click();await shot('16-klein')
// Alles löschen
await p.setViewportSize({width:390,height:844});await btn('Profil').click();p.once('dialog',d=>d.accept());await btn('Alle Daten löschen').click();await p.getByText('Wie viel musst du essen?').waitFor();ok(true,'Alles gelöscht')
})
