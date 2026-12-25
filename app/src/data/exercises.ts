import { normalize } from '../core/search'
import type { Exercise, Kind, Muscle } from '../core/types'

/** Übungskatalog, selbst zusammengestellt. Eine Zeile: Name | Gerät | Suchwörter | Art.
 *  Ohne Art gilt "weight" (kg × Wiederholungen).
 *  Achtung: Der Name bestimmt die Kennung, unter der alte Trainings gespeichert sind.
 *  Bestehende Namen deshalb nicht ändern, sondern Suchwörter ergänzen. */
const LIST: Record<Muscle, string> = {
  Brust: `
Bankdrücken | Langhantel | bench press flachbank
Schrägbankdrücken | Langhantel | incline bench press
Negativbankdrücken | Langhantel | decline bench press
Kurzhantel-Bankdrücken | Kurzhanteln | dumbbell bench press flachbank
Kurzhantel-Schrägbankdrücken | Kurzhanteln | incline dumbbell press
Kurzhantel-Negativbankdrücken | Kurzhanteln | decline dumbbell press
Bankdrücken an der Multipresse | Multipresse | smith machine bench press
Schrägbankdrücken an der Multipresse | Multipresse | smith machine incline press
Brustpresse | Maschine | chest press machine
Schräge Brustpresse | Maschine | incline chest press machine
Butterfly | Maschine | pec deck fly fliegende
Fliegende mit Kurzhanteln | Kurzhanteln | flys dumbbell fly
Schräge Fliegende mit Kurzhanteln | Kurzhanteln | incline fly flys
Cable Crossover | Kabelzug | kabelzug fliegende überkreuz fly
Kabelfliegende von unten | Kabelzug | low to high cable fly
Kabelfliegende von oben | Kabelzug | high to low cable fly
Kurzhantel-Überzüge | Kurzhantel | pullover
Bodendrücken | Langhantel | floor press
Squeeze Press | Kurzhanteln | hex press
Liegestütze | Körpergewicht | push up pushup | body
Liegestütze mit erhöhten Füßen | Körpergewicht | decline push up | body
Liegestütze erhöht | Körpergewicht | incline push up | body
Dips für die Brust | Dipstation | chest dips barren | body
Dips mit Unterstützung | Maschine | assisted dips dipmaschine
Landmine Press | Langhantel | landmine drücken`,
  Rücken: `
Klimmzüge | Klimmzugstange | pull up pullup obergriff | body
Klimmzüge im Untergriff | Klimmzugstange | chin up chinup | body
Klimmzüge im Neutralgriff | Klimmzugstange | neutral grip pull up parallelgriff | body
Klimmzüge mit Unterstützung | Maschine | assisted pull up klimmzugmaschine
Latziehen | Kabelzug | lat pulldown latzug
Latziehen eng | Kabelzug | close grip lat pulldown latzug
Latziehen im Untergriff | Kabelzug | reverse grip pulldown latzug
Einarmiges Latziehen | Kabelzug | single arm pulldown latzug
Latzug-Maschine | Maschine | lat pulldown machine plate loaded
Überzüge am Kabelzug | Kabelzug | straight arm pulldown lat pullover
Überzugmaschine | Maschine | pullover machine
Rudern am Kabelzug | Kabelzug | seated cable row sitzend kabelrudern
Rudern am Kabelzug breit | Kabelzug | wide grip cable row kabelrudern
Einarmiges Rudern am Kabelzug | Kabelzug | single arm cable row
Langhantelrudern | Langhantel | barbell row bent over vorgebeugt
Langhantelrudern im Untergriff | Langhantel | yates row underhand
Pendlay Row | Langhantel | pendlay rudern
Kurzhantelrudern | Kurzhantel | dumbbell row einarmig
Rudern auf der Schrägbank | Kurzhanteln | chest supported row brustgestützt
T-Bar-Rudern | T-Bar | t bar row
Rudermaschine sitzend | Maschine | row machine rudern hammer strength
Rudern an der Multipresse | Multipresse | smith machine row
Umgekehrtes Rudern | Körpergewicht | inverted row australian pull up | body
Seal Row | Langhantel | seal rudern
Kreuzheben | Langhantel | deadlift
Rack Pulls | Langhantel | rack pull teilkreuzheben
Rückenstrecker | Körpergewicht | hyperextension back extension | body
Rückenstrecker-Maschine | Maschine | back extension machine unterer rücken
Good Mornings | Langhantel | good morning
Shrugs mit Langhantel | Langhantel | schulterheben nacken trapez
Shrugs mit Kurzhanteln | Kurzhanteln | schulterheben nacken trapez
Shrugs an der Maschine | Maschine | schulterheben nacken trapez
Superman | Körpergewicht | rückenlage unterer rücken | time`,
  Schultern: `
Schulterdrücken mit Langhantel | Langhantel | overhead press military press ohp überkopfdrücken
Schulterdrücken mit Kurzhanteln | Kurzhanteln | dumbbell shoulder press
Schulterdrücken an der Maschine | Maschine | shoulder press machine schulterpresse
Schulterdrücken an der Multipresse | Multipresse | smith machine shoulder press
Arnold Press | Kurzhanteln | arnold drücken
Push Press | Langhantel | schwungdrücken
Seitheben | Kurzhanteln | lateral raise
Seitheben am Kabelzug | Kabelzug | cable lateral raise
Seitheben an der Maschine | Maschine | lateral raise machine
Seitheben vorgebeugt | Kurzhanteln | reverse fly rear delt hintere schulter
Frontheben | Kurzhanteln | front raise
Frontheben am Kabelzug | Kabelzug | cable front raise
Frontheben mit Scheibe | Hantelscheibe | plate front raise
Reverse Butterfly | Maschine | rear delt fly hintere schulter
Reverse Fly am Kabelzug | Kabelzug | rear delt cable fly hintere schulter
Face Pulls | Kabelzug | face pull hintere schulter
Aufrechtes Rudern | Langhantel | upright row sz
Aufrechtes Rudern am Kabelzug | Kabelzug | upright row cable
Außenrotation am Kabelzug | Kabelzug | external rotation rotatorenmanschette
Innenrotation am Kabelzug | Kabelzug | internal rotation rotatorenmanschette
Pike Push-ups | Körpergewicht | pike liegestütze | body
Handstand-Liegestütze | Körpergewicht | handstand push up | body
Handstand | Körpergewicht | handstand halten | time`,
  Bizeps: `
Langhantel-Curls | Langhantel | barbell curl bizepscurl
SZ-Curls | SZ-Stange | ez bar curl bizepscurl
Kurzhantel-Curls | Kurzhanteln | dumbbell curl bizepscurl
Hammercurls | Kurzhanteln | hammer curl
Schrägbank-Curls | Kurzhanteln | incline curl
Konzentrationscurls | Kurzhantel | concentration curl
Scottcurls | SZ-Stange | preacher curl scottbank
Scottcurls an der Maschine | Maschine | preacher curl machine
Bizepsmaschine | Maschine | bicep curl machine
Curls am Kabelzug | Kabelzug | cable curl bizepscurl
Hammercurls am Seil | Kabelzug | rope hammer curl kabelzug
Bayesian Curls | Kabelzug | bayesian cable curl
Spider Curls | Kurzhanteln | spider curl
Zottman Curls | Kurzhanteln | zottman curl
21er-Curls | SZ-Stange | 21s`,
  Trizeps: `
Trizepsdrücken am Seil | Kabelzug | rope pushdown triceps
Trizepsdrücken an der Stange | Kabelzug | bar pushdown triceps
Einarmiges Trizepsdrücken | Kabelzug | single arm pushdown triceps
Überkopf-Trizepsdrücken am Kabelzug | Kabelzug | overhead cable extension triceps
Überkopf-Trizepsdrücken mit Kurzhantel | Kurzhantel | overhead dumbbell extension french press
Skull Crushers | SZ-Stange | stirndrücken french press lying triceps extension
Trizepsdrücken liegend mit Kurzhanteln | Kurzhanteln | lying dumbbell triceps extension
Enges Bankdrücken | Langhantel | close grip bench press
Trizepsmaschine | Maschine | triceps extension machine
Dips-Maschine | Maschine | seated dip machine
Dips für den Trizeps | Dipstation | triceps dips barren | body
Bankdips | Körpergewicht | bench dips | body
Kickbacks | Kurzhantel | triceps kickback
Kickbacks am Kabelzug | Kabelzug | cable triceps kickback
Enge Liegestütze | Körpergewicht | diamond push up | body`,
  Unterarme: `
Handgelenkcurls | Langhantel | wrist curl
Umgekehrte Handgelenkcurls | Langhantel | reverse wrist curl
Reverse Curls | SZ-Stange | reverse curl obergriff
Griffkrafttrainer | Handtrainer | gripper hand grip
Unterarmroller | Roller | wrist roller | body
Hängen an der Stange | Klimmzugstange | dead hang aushängen | time
Scheiben halten | Hantelscheibe | plate pinch | time`,
  Beine: `
Kniebeugen | Langhantel | squat back squat beuge
Frontkniebeugen | Langhantel | front squat
Kniebeugen an der Multipresse | Multipresse | smith machine squat
Goblet Squats | Kurzhantel | goblet kniebeuge kettlebell
Kniebeugen ohne Gewicht | Körpergewicht | air squat bodyweight squat | body
Hackenschmidt-Kniebeugen | Maschine | hack squat
Pendulum Squat | Maschine | pendel kniebeuge
Belt Squat | Maschine | gürtel kniebeuge
Boxkniebeugen | Langhantel | box squat
Beinpresse | Maschine | leg press
Einbeinige Beinpresse | Maschine | single leg press
Beinstrecker | Maschine | leg extension quadrizeps
Beinbeuger liegend | Maschine | lying leg curl beincurl
Beinbeuger sitzend | Maschine | seated leg curl beincurl
Beinbeuger stehend | Maschine | standing leg curl beincurl
Nordic Curls | Körpergewicht | nordic hamstring curl | body
Rumänisches Kreuzheben | Langhantel | romanian deadlift rdl beinbeuger
Rumänisches Kreuzheben mit Kurzhanteln | Kurzhanteln | dumbbell rdl beinbeuger
Einbeiniges rumänisches Kreuzheben | Kurzhantel | single leg rdl
Kreuzheben mit gestreckten Beinen | Langhantel | stiff leg deadlift
Ausfallschritte | Kurzhanteln | lunges
Ausfallschritte im Gehen | Kurzhanteln | walking lunges
Ausfallschritte rückwärts | Kurzhanteln | reverse lunges
Ausfallschritte mit Langhantel | Langhantel | barbell lunges
Bulgarian Split Squats | Kurzhanteln | bulgarische kniebeuge
Bulgarian Split Squats an der Multipresse | Multipresse | smith machine split squat
Step-ups | Kurzhanteln | step up aufsteiger
Pistol Squats | Körpergewicht | einbeinige kniebeuge | body
Sissy Squats | Körpergewicht | sissy kniebeuge | body
Adduktorenmaschine | Maschine | adductor innenschenkel
Wandsitzen | Körpergewicht | wall sit | time
Box Jumps | Kasten | kastensprünge | body
Sprungkniebeugen | Körpergewicht | jump squat | body`,
  Po: `
Hip Thrusts | Langhantel | hüftheben glute bridge hip thrust
Hip Thrusts an der Maschine | Maschine | hip thrust machine glute drive
Hip Thrusts an der Multipresse | Multipresse | smith machine hip thrust
Glute Bridge | Körpergewicht | beckenheben | body
Glute Kickbacks am Kabelzug | Kabelzug | cable kickback pokick
Glute-Kickback-Maschine | Maschine | glute kickback machine
Abduktorenmaschine | Maschine | abductor außenschenkel
Abduktion am Kabelzug | Kabelzug | cable hip abduction
Pull-Through am Kabelzug | Kabelzug | cable pull through
Sumo-Kreuzheben | Langhantel | sumo deadlift
Sumo-Kniebeugen | Kurzhantel | sumo squat
Crab Walk mit Band | Widerstandsband | monster walk band | body`,
  Waden: `
Wadenheben stehend | Maschine | standing calf raise
Wadenheben sitzend | Maschine | seated calf raise
Wadenheben an der Beinpresse | Maschine | calf press leg press
Wadenheben an der Multipresse | Multipresse | smith machine calf raise
Wadenheben einbeinig | Kurzhantel | single leg calf raise
Wadenheben ohne Gewicht | Körpergewicht | bodyweight calf raise | body
Donkey Calf Raises | Maschine | esel wadenheben
Tibialis Raises | Körpergewicht | schienbein | body`,
  Bauch: `
Crunches | Körpergewicht | crunch bauchpresse | body
Sit-ups | Körpergewicht | situp | body
Bauchmaschine | Maschine | ab crunch machine
Crunches am Kabelzug | Kabelzug | cable crunch
Schräge Crunches | Körpergewicht | oblique crunch seitliche | body
Fahrrad-Crunches | Körpergewicht | bicycle crunch | body
Reverse Crunches | Körpergewicht | reverse crunch | body
Hängendes Beinheben | Klimmzugstange | hanging leg raise | body
Hängendes Knieheben | Klimmzugstange | hanging knee raise | body
Beinheben im Liegen | Körpergewicht | lying leg raise | body
Beinheben am Dipständer | Dipstation | captains chair leg raise | body
Toes to Bar | Klimmzugstange | füße zur stange | body
Russian Twists | Hantelscheibe | russischer twist
Holzhacker am Kabelzug | Kabelzug | wood chop cable twist
Rumpfdrehmaschine | Maschine | torso rotation
Pallof Press | Kabelzug | pallof
Ab Wheel | Bauchroller | ab roller rollout | body
V-ups | Körpergewicht | klappmesser | body
Dead Bug | Körpergewicht | käfer | body
Seitbeugen | Kurzhantel | side bend
Plank | Körpergewicht | unterarmstütz planke | time
Seitlicher Plank | Körpergewicht | side plank seitstütz | time
Hollow Hold | Körpergewicht | hollow body | time
L-Sit | Dipstation | l sit | time`,
  Ganzkörper: `
Umsetzen | Langhantel | power clean
Umsetzen und Stoßen | Langhantel | clean and jerk
Reißen | Langhantel | snatch
Thruster | Langhantel | thrusters
Kettlebell Swings | Kettlebell | swing
Kettlebell Clean and Press | Kettlebell | kettlebell umsetzen drücken
Turkish Get-up | Kettlebell | türkisches aufstehen
Trap-Bar-Kreuzheben | Trap-Bar | trap bar deadlift hex bar
Farmers Walk | Kurzhanteln | farmers carry | time
Burpees | Körpergewicht | burpee | body
Mountain Climbers | Körpergewicht | bergsteiger | time
Medizinball-Slams | Medizinball | ball slam
Wall Balls | Medizinball | wall ball
Muscle-ups | Klimmzugstange | muscle up | body
Battle Ropes | Seile | battle rope | time
Schlitten schieben | Schlitten | sled push | time
Hampelmänner | Körpergewicht | jumping jacks | body
Dehnen | Matte | stretching mobility beweglichkeit | cardio
Yoga | Matte | mobility beweglichkeit | cardio`,
  Cardio: `
Laufband | Laufband | treadmill joggen laufen | cardio
Gehen mit Steigung | Laufband | incline walk 12 3 30 | cardio
Laufen draußen | | joggen running | cardio
Spazieren | | walking gehen schritte | cardio
Crosstrainer | Crosstrainer | elliptical ellipsentrainer | cardio
Fahrradergometer | Ergometer | bike spinning rad | cardio
Radfahren draußen | Fahrrad | cycling | cardio
Rudergerät | Ruderergometer | rowing machine concept2 rudern | cardio
Stepper | Stepper | stairmaster treppensteiger | cardio
Airbike | Airbike | assault bike | cardio
Skiergometer | Skiergometer | ski erg | cardio
Seilspringen | Springseil | jump rope | cardio
Schwimmen | | swimming | cardio
HIIT | | intervalltraining tabata | cardio
Boxen | | boxsack kampfsport | cardio
Fußball | | soccer | cardio
Wandern | | hiking | cardio`,
}

export const exercises: Exercise[] = (Object.entries(LIST) as [Muscle, string][]).flatMap(([muscle, text]) =>
  text.trim().split('\n').map((line): Exercise => {
    const [name, equipment, aliases, kind] = line.split('|').map((s) => s.trim())
    return {
      id: normalize(name!).replaceAll(' ', '-'),
      name: name!,
      muscle,
      kind: (kind || 'weight') as Kind,
      equipment: equipment || undefined,
      aliases: aliases ? [aliases] : [],
    }
  }),
)
