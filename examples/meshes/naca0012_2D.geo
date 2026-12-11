SetFactory("OpenCASCADE");
// AirfoilGmsh: structured C-mesh of naca0012: 2D, quadrilaterals, curved inlet.
// Written by AirfoilGmsh.create_geofile. The parameters below can be changed in the Gmsh GUI (Parameters/...).

// ---- Parameters (lengths in chords)
AoA_deg = DefineNumber[ 4.0, Name "Parameters/AoA" ];   // angle of attack in degrees; the free stream is along +x
AoA = AoA_deg*Pi/180;
chord = 1.0;
C = DefineNumber[ 6.0, Name "Parameters/C" ];   // inlet: half circle of radius C; limits y = ±C
L = DefineNumber[ 6.0, Name "Parameters/L" ];   // outlet x = L
X_inlet = -C;
Y_limits = C;
N_airfoil_top = DefineNumber[ 40, Name "Parameters/N_airfoil_top" ];   // nodes on the upper surface, x = 0.07 to the trailing edge
N_airfoil_bottom = DefineNumber[ 40, Name "Parameters/N_airfoil_bottom" ];   // nodes on the lower surface
N_inlet = DefineNumber[ 24, Name "Parameters/N_inlet" ];   // nodes around the leading edge: its spline, the band arc and the inlet
Refinement_offset = DefineNumber[ 0.1, Name "Parameters/Refinement_offset" ];   // thickness of the refinement band
N_refinement = DefineNumber[ 18, Name "Parameters/N_refinement" ];   // nodes across it
P_refinement = DefineNumber[ 1.15, Name "Parameters/P_refinement" ];   // growth ratio across it, from the wall
N_vertical = DefineNumber[ 20, Name "Parameters/N_vertical" ];   // nodes from the band to the limits and the inlet
P_vertical = DefineNumber[ 1.18, Name "Parameters/P_vertical" ];   // growth ratio, outward
N_shear = DefineNumber[ 30, Name "Parameters/N_shear" ];   // nodes along the wake, trailing edge to outlet
P_shear = DefineNumber[ 1.1, Name "Parameters/P_shear" ];   // growth ratio, downstream

// ---- Airfoil
Point(1) = {(1.0)*Cos(AoA) + (-1.6653345369377347e-17)*Sin(AoA), -(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA), 0};
Point(2) = {(0.9997532801828658)*Cos(AoA) + (3.585497734286125e-5)*Sin(AoA), -(0.9997532801828658)*Sin(AoA) + (3.585497734286125e-5)*Cos(AoA), 0};
Point(3) = {(0.9990133642141358)*Cos(AoA) + (0.00014331563575323001)*Sin(AoA), -(0.9990133642141358)*Sin(AoA) + (0.00014331563575323001)*Cos(AoA), 0};
Point(4) = {(0.99778098230154)*Cos(AoA) + (0.00032206988884175836)*Sin(AoA), -(0.99778098230154)*Sin(AoA) + (0.00032206988884175836)*Cos(AoA), 0};
Point(5) = {(0.9960573506572389)*Cos(AoA) + (0.0005716000292991741)*Sin(AoA), -(0.9960573506572389)*Sin(AoA) + (0.0005716000292991741)*Cos(AoA), 0};
Point(6) = {(0.9938441702975689)*Cos(AoA) + (0.0008911863437026684)*Sin(AoA), -(0.9938441702975689)*Sin(AoA) + (0.0008911863437026684)*Cos(AoA), 0};
Point(7) = {(0.9911436253643444)*Cos(AoA) + (0.0012799120935556934)*Sin(AoA), -(0.9911436253643444)*Sin(AoA) + (0.0012799120935556934)*Cos(AoA), 0};
Point(8) = {(0.9879583809693737)*Cos(AoA) + (0.0017366697845421024)*Sin(AoA), -(0.9879583809693737)*Sin(AoA) + (0.0017366697845421024)*Cos(AoA), 0};
Point(9) = {(0.9842915805643155)*Cos(AoA) + (0.0022601686260314974)*Sin(AoA), -(0.9842915805643155)*Sin(AoA) + (0.0022601686260314974)*Cos(AoA), 0};
Point(10) = {(0.9801468428384714)*Cos(AoA) + (0.00284894306464101)*Sin(AoA), -(0.9801468428384714)*Sin(AoA) + (0.00284894306464101)*Cos(AoA), 0};
Point(11) = {(0.9755282581475768)*Cos(AoA) + (0.003501362259450333)*Sin(AoA), -(0.9755282581475768)*Sin(AoA) + (0.003501362259450333)*Cos(AoA), 0};
Point(12) = {(0.9704403844771128)*Cos(AoA) + (0.004215640352576316)*Sin(AoA), -(0.9704403844771128)*Sin(AoA) + (0.004215640352576316)*Cos(AoA), 0};
Point(13) = {(0.9648882429441257)*Cos(AoA) + (0.004989847377476505)*Sin(AoA), -(0.9648882429441257)*Sin(AoA) + (0.004989847377476505)*Cos(AoA), 0};
Point(14) = {(0.9588773128419905)*Cos(AoA) + (0.005821920638777595)*Sin(AoA), -(0.9588773128419905)*Sin(AoA) + (0.005821920638777595)*Cos(AoA), 0};
Point(15) = {(0.9524135262330097)*Cos(AoA) + (0.006709676391771171)*Sin(AoA), -(0.9524135262330097)*Sin(AoA) + (0.006709676391771171)*Cos(AoA), 0};
Point(16) = {(0.9455032620941839)*Cos(AoA) + (0.007650821647081446)*Sin(AoA), -(0.9455032620941839)*Sin(AoA) + (0.007650821647081446)*Cos(AoA), 0};
Point(17) = {(0.9381533400219317)*Cos(AoA) + (0.00864296592645628)*Sin(AoA), -(0.9381533400219317)*Sin(AoA) + (0.00864296592645628)*Cos(AoA), 0};
Point(18) = {(0.9303710135019718)*Cos(AoA) + (0.00968363279915308)*Sin(AoA), -(0.9303710135019718)*Sin(AoA) + (0.00968363279915308)*Cos(AoA), 0};
Point(19) = {(0.9221639627510075)*Cos(AoA) + (0.010770271034939946)*Sin(AoA), -(0.9221639627510075)*Sin(AoA) + (0.010770271034939946)*Cos(AoA), 0};
Point(20) = {(0.9135402871372809)*Cos(AoA) + (0.011900265219204977)*Sin(AoA), -(0.9135402871372809)*Sin(AoA) + (0.011900265219204977)*Cos(AoA), 0};
Point(21) = {(0.9045084971874737)*Cos(AoA) + (0.013070945687907858)*Sin(AoA), -(0.9045084971874737)*Sin(AoA) + (0.013070945687907858)*Cos(AoA), 0};
Point(22) = {(0.8950775061878452)*Cos(AoA) + (0.014279597654915509)*Sin(AoA), -(0.8950775061878452)*Sin(AoA) + (0.014279597654915509)*Cos(AoA), 0};
Point(23) = {(0.8852566213878945)*Cos(AoA) + (0.015523469421390866)*Sin(AoA), -(0.8852566213878945)*Sin(AoA) + (0.015523469421390866)*Cos(AoA), 0};
Point(24) = {(0.8750555348152298)*Cos(AoA) + (0.016799779576059572)*Sin(AoA), -(0.8750555348152298)*Sin(AoA) + (0.016799779576059572)*Cos(AoA), 0};
Point(25) = {(0.8644843137107057)*Cos(AoA) + (0.018105723116045153)*Sin(AoA), -(0.8644843137107057)*Sin(AoA) + (0.018105723116045153)*Cos(AoA), 0};
Point(26) = {(0.8535533905932737)*Cos(AoA) + (0.019438476440169234)*Sin(AoA), -(0.8535533905932737)*Sin(AoA) + (0.019438476440169234)*Cos(AoA), 0};
Point(27) = {(0.8422735529643444)*Cos(AoA) + (0.02079520118979815)*Sin(AoA), -(0.8422735529643444)*Sin(AoA) + (0.02079520118979815)*Cos(AoA), 0};
Point(28) = {(0.8306559326618259)*Cos(AoA) + (0.022173046936058448)*Sin(AoA), -(0.8306559326618259)*Sin(AoA) + (0.022173046936058448)*Cos(AoA), 0};
Point(29) = {(0.8187119948743449)*Cos(AoA) + (0.02356915273614531)*Sin(AoA), -(0.8187119948743449)*Sin(AoA) + (0.02356915273614531)*Cos(AoA), 0};
Point(30) = {(0.8064535268264881)*Cos(AoA) + (0.02498064760508269)*Sin(AoA), -(0.8064535268264881)*Sin(AoA) + (0.02498064760508269)*Cos(AoA), 0};
Point(31) = {(0.7938926261462365)*Cos(AoA) + (0.026404649972245096)*Sin(AoA), -(0.7938926261462365)*Sin(AoA) + (0.026404649972245096)*Cos(AoA), 0};
Point(32) = {(0.7810416889260654)*Cos(AoA) + (0.027838266213813165)*Sin(AoA), -(0.7810416889260654)*Sin(AoA) + (0.027838266213813165)*Cos(AoA), 0};
Point(33) = {(0.7679133974894983)*Cos(AoA) + (0.029278588372709753)*Sin(AoA), -(0.7679133974894983)*Sin(AoA) + (0.029278588372709753)*Cos(AoA), 0};
Point(34) = {(0.7545207078751857)*Cos(AoA) + (0.030722691196082192)*Sin(AoA), -(0.7545207078751857)*Sin(AoA) + (0.030722691196082192)*Cos(AoA), 0};
Point(35) = {(0.7408768370508575)*Cos(AoA) + (0.032167628636715184)*Sin(AoA), -(0.7408768370508575)*Sin(AoA) + (0.032167628636715184)*Cos(AoA), 0};
Point(36) = {(0.7269952498697734)*Cos(AoA) + (0.0336104299785611)*Sin(AoA), -(0.7269952498697734)*Sin(AoA) + (0.0336104299785611)*Cos(AoA), 0};
Point(37) = {(0.7128896457825363)*Cos(AoA) + (0.03504809575760436)*Sin(AoA), -(0.7128896457825363)*Sin(AoA) + (0.03504809575760436)*Cos(AoA), 0};
Point(38) = {(0.6985739453173903)*Cos(AoA) + (0.03647759365729001)*Sin(AoA), -(0.6985739453173903)*Sin(AoA) + (0.03647759365729001)*Cos(AoA), 0};
Point(39) = {(0.684062276342339)*Cos(AoA) + (0.03789585456257945)*Sin(AoA), -(0.684062276342339)*Sin(AoA) + (0.03789585456257945)*Cos(AoA), 0};
Point(40) = {(0.6693689601226457)*Cos(AoA) + (0.03929976895821889)*Sin(AoA), -(0.6693689601226457)*Sin(AoA) + (0.03929976895821889)*Cos(AoA), 0};
Point(41) = {(0.6545084971874737)*Cos(AoA) + (0.04068618385493764)*Sin(AoA), -(0.6545084971874737)*Sin(AoA) + (0.04068618385493764)*Cos(AoA), 0};
Point(42) = {(0.6394955530196146)*Cos(AoA) + (0.042051900422034084)*Sin(AoA), -(0.6394955530196146)*Sin(AoA) + (0.042051900422034084)*Cos(AoA), 0};
Point(43) = {(0.6243449435824273)*Cos(AoA) + (0.043393672496179515)*Sin(AoA), -(0.6243449435824273)*Sin(AoA) + (0.043393672496179515)*Cos(AoA), 0};
Point(44) = {(0.6090716206982713)*Cos(AoA) + (0.04470820612438292)*Sin(AoA), -(0.6090716206982713)*Sin(AoA) + (0.04470820612438292)*Cos(AoA), 0};
Point(45) = {(0.5936906572928623)*Cos(AoA) + (0.04599216028405789)*Sin(AoA), -(0.5936906572928623)*Sin(AoA) + (0.04599216028405789)*Cos(AoA), 0};
Point(46) = {(0.5782172325201154)*Cos(AoA) + (0.04724214890522447)*Sin(AoA), -(0.5782172325201154)*Sin(AoA) + (0.04724214890522447)*Cos(AoA), 0};
Point(47) = {(0.5626666167821521)*Cos(AoA) + (0.04845474429931569)*Sin(AoA), -(0.5626666167821521)*Sin(AoA) + (0.04845474429931569)*Cos(AoA), 0};
Point(48) = {(0.547054156659257)*Cos(AoA) + (0.049626482076146096)*Sin(AoA), -(0.547054156659257)*Sin(AoA) + (0.049626482076146096)*Cos(AoA), 0};
Point(49) = {(0.5313952597646567)*Cos(AoA) + (0.05075386760567813)*Sin(AoA), -(0.5313952597646567)*Sin(AoA) + (0.05075386760567813)*Cos(AoA), 0};
Point(50) = {(0.5157053795390641)*Cos(AoA) + (0.05183338405467553)*Sin(AoA), -(0.5157053795390641)*Sin(AoA) + (0.05183338405467553)*Cos(AoA), 0};
Point(51) = {(0.49999999999999994)*Cos(AoA) + (0.05286150200057158)*Sin(AoA), -(0.49999999999999994)*Sin(AoA) + (0.05286150200057158)*Cos(AoA), 0};
Point(52) = {(0.4842946204609358)*Cos(AoA) + (0.05383469059634053)*Sin(AoA), -(0.4842946204609358)*Sin(AoA) + (0.05383469059634053)*Cos(AoA), 0};
Point(53) = {(0.46860474023534326)*Cos(AoA) + (0.054749430231301445)*Sin(AoA), -(0.46860474023534326)*Sin(AoA) + (0.054749430231301445)*Cos(AoA), 0};
Point(54) = {(0.45294584334074284)*Cos(AoA) + (0.05560222660406582)*Sin(AoA), -(0.45294584334074284)*Sin(AoA) + (0.05560222660406582)*Cos(AoA), 0};
Point(55) = {(0.43733338321784787)*Cos(AoA) + (0.0563896260957385)*Sin(AoA), -(0.43733338321784787)*Sin(AoA) + (0.0563896260957385)*Cos(AoA), 0};
Point(56) = {(0.4217827674798845)*Cos(AoA) + (0.05710823230446014)*Sin(AoA), -(0.4217827674798845)*Sin(AoA) + (0.05710823230446014)*Cos(AoA), 0};
Point(57) = {(0.40630934270713764)*Cos(AoA) + (0.05775472357689038)*Sin(AoA), -(0.40630934270713764)*Sin(AoA) + (0.05775472357689038)*Cos(AoA), 0};
Point(58) = {(0.39092837930172863)*Cos(AoA) + (0.058325871348717424)*Sin(AoA), -(0.39092837930172863)*Sin(AoA) + (0.058325871348717424)*Cos(AoA), 0};
Point(59) = {(0.37565505641757263)*Cos(AoA) + (0.058818559085144204)*Sin(AoA), -(0.37565505641757263)*Sin(AoA) + (0.058818559085144204)*Cos(AoA), 0};
Point(60) = {(0.36050444698038536)*Cos(AoA) + (0.059229801593930057)*Sin(AoA), -(0.36050444698038536)*Sin(AoA) + (0.059229801593930057)*Cos(AoA), 0};
Point(61) = {(0.3454915028125263)*Cos(AoA) + (0.05955676446829195)*Sin(AoA), -(0.3454915028125263)*Sin(AoA) + (0.05955676446829195)*Cos(AoA), 0};
Point(62) = {(0.33063103987735426)*Cos(AoA) + (0.059796783405095436)*Sin(AoA), -(0.33063103987735426)*Sin(AoA) + (0.059796783405095436)*Cos(AoA), 0};
Point(63) = {(0.31593772365766093)*Cos(AoA) + (0.05994738313552805)*Sin(AoA), -(0.31593772365766093)*Sin(AoA) + (0.05994738313552805)*Cos(AoA), 0};
Point(64) = {(0.30142605468260975)*Cos(AoA) + (0.06000629570105004)*Sin(AoA), -(0.30142605468260975)*Sin(AoA) + (0.06000629570105004)*Cos(AoA), 0};
Point(65) = {(0.28711035421746367)*Cos(AoA) + (0.059971477806986626)*Sin(AoA), -(0.28711035421746367)*Sin(AoA) + (0.059971477806986626)*Cos(AoA), 0};
Point(66) = {(0.27300475013022657)*Cos(AoA) + (0.05984112698974273)*Sin(AoA), -(0.27300475013022657)*Sin(AoA) + (0.05984112698974273)*Cos(AoA), 0};
Point(67) = {(0.2591231629491423)*Cos(AoA) + (0.05961369634129817)*Sin(AoA), -(0.2591231629491423)*Sin(AoA) + (0.05961369634129817)*Cos(AoA), 0};
Point(68) = {(0.24547929212481429)*Cos(AoA) + (0.05928790754632874)*Sin(AoA), -(0.24547929212481429)*Sin(AoA) + (0.05928790754632874)*Cos(AoA), 0};
Point(69) = {(0.23208660251050173)*Cos(AoA) + (0.05886276200289238)*Sin(AoA), -(0.23208660251050173)*Sin(AoA) + (0.05886276200289238)*Cos(AoA), 0};
Point(70) = {(0.2189583110739347)*Cos(AoA) + (0.058337549816940816)*Sin(AoA), -(0.2189583110739347)*Sin(AoA) + (0.058337549816940816)*Cos(AoA), 0};
Point(71) = {(0.20610737385376343)*Cos(AoA) + (0.05771185648374225)*Sin(AoA), -(0.20610737385376343)*Sin(AoA) + (0.05771185648374225)*Cos(AoA), 0};
Point(72) = {(0.1935464731735117)*Cos(AoA) + (0.056985567095343526)*Sin(AoA), -(0.1935464731735117)*Sin(AoA) + (0.056985567095343526)*Cos(AoA), 0};
Point(73) = {(0.18128800512565513)*Cos(AoA) + (0.05615886794211995)*Sin(AoA), -(0.18128800512565513)*Sin(AoA) + (0.05615886794211995)*Cos(AoA), 0};
Point(74) = {(0.16934406733817403)*Cos(AoA) + (0.05523224540787801)*Sin(AoA), -(0.16934406733817403)*Sin(AoA) + (0.05523224540787801)*Cos(AoA), 0};
Point(75) = {(0.15772644703565564)*Cos(AoA) + (0.05420648209146201)*Sin(AoA), -(0.15772644703565564)*Sin(AoA) + (0.05420648209146201)*Cos(AoA), 0};
Point(76) = {(0.1464466094067262)*Cos(AoA) + (0.05308265012290848)*Sin(AoA), -(0.1464466094067262)*Sin(AoA) + (0.05308265012290848)*Cos(AoA), 0};
Point(77) = {(0.13551568628929422)*Cos(AoA) + (0.05186210167840387)*Sin(AoA), -(0.13551568628929422)*Sin(AoA) + (0.05186210167840387)*Cos(AoA), 0};
Point(78) = {(0.12494446518477026)*Cos(AoA) + (0.05054645673511799)*Sin(AoA), -(0.12494446518477026)*Sin(AoA) + (0.05054645673511799)*Cos(AoA), 0};
Point(79) = {(0.11474337861210537)*Cos(AoA) + (0.0491375881438825)*Sin(AoA), -(0.11474337861210537)*Sin(AoA) + (0.0491375881438825)*Cos(AoA), 0};
Point(80) = {(0.1049224938121548)*Cos(AoA) + (0.04763760413412948)*Sin(AoA), -(0.1049224938121548)*Sin(AoA) + (0.04763760413412948)*Cos(AoA), 0};
Point(81) = {(0.09549150281252627)*Cos(AoA) + (0.046048828400968606)*Sin(AoA), -(0.09549150281252627)*Sin(AoA) + (0.046048828400968606)*Cos(AoA), 0};
Point(82) = {(0.08645971286271908)*Cos(AoA) + (0.04437377795824261)*Sin(AoA), -(0.08645971286271908)*Sin(AoA) + (0.04437377795824261)*Cos(AoA), 0};
Point(83) = {(0.07783603724899246)*Cos(AoA) + (0.04261513897335709)*Sin(AoA), -(0.07783603724899246)*Sin(AoA) + (0.04261513897335709)*Cos(AoA), 0};
Point(84) = {(0.06962898649802818)*Cos(AoA) + (0.040775740829154784)*Sin(AoA), -(0.06962898649802818)*Sin(AoA) + (0.040775740829154784)*Cos(AoA), 0};
Point(85) = {(0.06184665997806821)*Cos(AoA) + (0.038858528684650735)*Sin(AoA), -(0.06184665997806821)*Sin(AoA) + (0.038858528684650735)*Cos(AoA), 0};
Point(86) = {(0.05449673790581605)*Cos(AoA) + (0.03686653482965823)*Sin(AoA), -(0.05449673790581605)*Sin(AoA) + (0.03686653482965823)*Cos(AoA), 0};
Point(87) = {(0.04758647376699021)*Cos(AoA) + (0.03480284914785652)*Sin(AoA), -(0.04758647376699021)*Sin(AoA) + (0.03480284914785652)*Cos(AoA), 0};
Point(88) = {(0.04112268715800943)*Cos(AoA) + (0.032670589018369396)*Sin(AoA), -(0.04112268715800943)*Sin(AoA) + (0.032670589018369396)*Cos(AoA), 0};
Point(89) = {(0.03511175705587427)*Cos(AoA) + (0.030472868997188853)*Sin(AoA), -(0.03511175705587427)*Sin(AoA) + (0.030472868997188853)*Cos(AoA), 0};
Point(90) = {(0.029559615522887273)*Cos(AoA) + (0.028212770626595305)*Sin(AoA), -(0.029559615522887273)*Sin(AoA) + (0.028212770626595305)*Cos(AoA), 0};
Point(91) = {(0.024471741852423234)*Cos(AoA) + (0.025893312722965616)*Sin(AoA), -(0.024471741852423234)*Sin(AoA) + (0.025893312722965616)*Cos(AoA), 0};
Point(92) = {(0.019853157161528467)*Cos(AoA) + (0.023517422490961525)*Sin(AoA), -(0.019853157161528467)*Sin(AoA) + (0.023517422490961525)*Cos(AoA), 0};
Point(93) = {(0.015708419435684462)*Cos(AoA) + (0.02108790780505097)*Sin(AoA), -(0.015708419435684462)*Sin(AoA) + (0.02108790780505097)*Cos(AoA), 0};
Point(94) = {(0.012041619030626283)*Cos(AoA) + (0.018607430987707826)*Sin(AoA), -(0.012041619030626283)*Sin(AoA) + (0.018607430987707826)*Cos(AoA), 0};
Point(95) = {(0.00885637463565564)*Cos(AoA) + (0.016078484397593382)*Sin(AoA), -(0.00885637463565564)*Sin(AoA) + (0.016078484397593382)*Cos(AoA), 0};
Point(96) = {(0.006155829702431115)*Cos(AoA) + (0.013503368120745462)*Sin(AoA), -(0.006155829702431115)*Sin(AoA) + (0.013503368120745462)*Cos(AoA), 0};
Point(97) = {(0.003942649342761062)*Cos(AoA) + (0.010884170033550924)*Sin(AoA), -(0.003942649342761062)*Sin(AoA) + (0.010884170033550924)*Cos(AoA), 0};
Point(98) = {(0.002219017698460002)*Cos(AoA) + (0.008222748478370042)*Sin(AoA), -(0.002219017698460002)*Sin(AoA) + (0.008222748478370042)*Cos(AoA), 0};
Point(99) = {(0.0009866357858642205)*Cos(AoA) + (0.005520717761490832)*Sin(AoA), -(0.0009866357858642205)*Sin(AoA) + (0.005520717761490832)*Cos(AoA), 0};
Point(100) = {(0.0002467198171342)*Cos(AoA) + (0.002779436649037651)*Sin(AoA), -(0.0002467198171342)*Sin(AoA) + (0.002779436649037651)*Cos(AoA), 0};
Point(101) = {(0.0)*Cos(AoA) + (0.0)*Sin(AoA), -(0.0)*Sin(AoA) + (0.0)*Cos(AoA), 0};
Point(102) = {(0.0002467198171342)*Cos(AoA) + (-0.002779436649037651)*Sin(AoA), -(0.0002467198171342)*Sin(AoA) + (-0.002779436649037651)*Cos(AoA), 0};
Point(103) = {(0.0009866357858642205)*Cos(AoA) + (-0.005520717761490832)*Sin(AoA), -(0.0009866357858642205)*Sin(AoA) + (-0.005520717761490832)*Cos(AoA), 0};
Point(104) = {(0.002219017698460002)*Cos(AoA) + (-0.008222748478370042)*Sin(AoA), -(0.002219017698460002)*Sin(AoA) + (-0.008222748478370042)*Cos(AoA), 0};
Point(105) = {(0.003942649342761062)*Cos(AoA) + (-0.010884170033550924)*Sin(AoA), -(0.003942649342761062)*Sin(AoA) + (-0.010884170033550924)*Cos(AoA), 0};
Point(106) = {(0.006155829702431115)*Cos(AoA) + (-0.013503368120745462)*Sin(AoA), -(0.006155829702431115)*Sin(AoA) + (-0.013503368120745462)*Cos(AoA), 0};
Point(107) = {(0.00885637463565564)*Cos(AoA) + (-0.016078484397593382)*Sin(AoA), -(0.00885637463565564)*Sin(AoA) + (-0.016078484397593382)*Cos(AoA), 0};
Point(108) = {(0.012041619030626283)*Cos(AoA) + (-0.018607430987707826)*Sin(AoA), -(0.012041619030626283)*Sin(AoA) + (-0.018607430987707826)*Cos(AoA), 0};
Point(109) = {(0.015708419435684462)*Cos(AoA) + (-0.02108790780505097)*Sin(AoA), -(0.015708419435684462)*Sin(AoA) + (-0.02108790780505097)*Cos(AoA), 0};
Point(110) = {(0.019853157161528467)*Cos(AoA) + (-0.023517422490961525)*Sin(AoA), -(0.019853157161528467)*Sin(AoA) + (-0.023517422490961525)*Cos(AoA), 0};
Point(111) = {(0.024471741852423234)*Cos(AoA) + (-0.025893312722965616)*Sin(AoA), -(0.024471741852423234)*Sin(AoA) + (-0.025893312722965616)*Cos(AoA), 0};
Point(112) = {(0.029559615522887273)*Cos(AoA) + (-0.028212770626595305)*Sin(AoA), -(0.029559615522887273)*Sin(AoA) + (-0.028212770626595305)*Cos(AoA), 0};
Point(113) = {(0.03511175705587427)*Cos(AoA) + (-0.030472868997188853)*Sin(AoA), -(0.03511175705587427)*Sin(AoA) + (-0.030472868997188853)*Cos(AoA), 0};
Point(114) = {(0.04112268715800943)*Cos(AoA) + (-0.032670589018369396)*Sin(AoA), -(0.04112268715800943)*Sin(AoA) + (-0.032670589018369396)*Cos(AoA), 0};
Point(115) = {(0.04758647376699021)*Cos(AoA) + (-0.03480284914785652)*Sin(AoA), -(0.04758647376699021)*Sin(AoA) + (-0.03480284914785652)*Cos(AoA), 0};
Point(116) = {(0.05449673790581605)*Cos(AoA) + (-0.03686653482965823)*Sin(AoA), -(0.05449673790581605)*Sin(AoA) + (-0.03686653482965823)*Cos(AoA), 0};
Point(117) = {(0.06184665997806821)*Cos(AoA) + (-0.038858528684650735)*Sin(AoA), -(0.06184665997806821)*Sin(AoA) + (-0.038858528684650735)*Cos(AoA), 0};
Point(118) = {(0.06962898649802818)*Cos(AoA) + (-0.040775740829154784)*Sin(AoA), -(0.06962898649802818)*Sin(AoA) + (-0.040775740829154784)*Cos(AoA), 0};
Point(119) = {(0.07783603724899246)*Cos(AoA) + (-0.04261513897335709)*Sin(AoA), -(0.07783603724899246)*Sin(AoA) + (-0.04261513897335709)*Cos(AoA), 0};
Point(120) = {(0.08645971286271908)*Cos(AoA) + (-0.04437377795824261)*Sin(AoA), -(0.08645971286271908)*Sin(AoA) + (-0.04437377795824261)*Cos(AoA), 0};
Point(121) = {(0.09549150281252627)*Cos(AoA) + (-0.046048828400968606)*Sin(AoA), -(0.09549150281252627)*Sin(AoA) + (-0.046048828400968606)*Cos(AoA), 0};
Point(122) = {(0.1049224938121548)*Cos(AoA) + (-0.04763760413412948)*Sin(AoA), -(0.1049224938121548)*Sin(AoA) + (-0.04763760413412948)*Cos(AoA), 0};
Point(123) = {(0.11474337861210537)*Cos(AoA) + (-0.0491375881438825)*Sin(AoA), -(0.11474337861210537)*Sin(AoA) + (-0.0491375881438825)*Cos(AoA), 0};
Point(124) = {(0.12494446518477026)*Cos(AoA) + (-0.05054645673511799)*Sin(AoA), -(0.12494446518477026)*Sin(AoA) + (-0.05054645673511799)*Cos(AoA), 0};
Point(125) = {(0.13551568628929422)*Cos(AoA) + (-0.05186210167840387)*Sin(AoA), -(0.13551568628929422)*Sin(AoA) + (-0.05186210167840387)*Cos(AoA), 0};
Point(126) = {(0.1464466094067262)*Cos(AoA) + (-0.05308265012290848)*Sin(AoA), -(0.1464466094067262)*Sin(AoA) + (-0.05308265012290848)*Cos(AoA), 0};
Point(127) = {(0.15772644703565564)*Cos(AoA) + (-0.05420648209146201)*Sin(AoA), -(0.15772644703565564)*Sin(AoA) + (-0.05420648209146201)*Cos(AoA), 0};
Point(128) = {(0.16934406733817403)*Cos(AoA) + (-0.05523224540787801)*Sin(AoA), -(0.16934406733817403)*Sin(AoA) + (-0.05523224540787801)*Cos(AoA), 0};
Point(129) = {(0.18128800512565513)*Cos(AoA) + (-0.05615886794211995)*Sin(AoA), -(0.18128800512565513)*Sin(AoA) + (-0.05615886794211995)*Cos(AoA), 0};
Point(130) = {(0.1935464731735117)*Cos(AoA) + (-0.056985567095343526)*Sin(AoA), -(0.1935464731735117)*Sin(AoA) + (-0.056985567095343526)*Cos(AoA), 0};
Point(131) = {(0.20610737385376343)*Cos(AoA) + (-0.05771185648374225)*Sin(AoA), -(0.20610737385376343)*Sin(AoA) + (-0.05771185648374225)*Cos(AoA), 0};
Point(132) = {(0.2189583110739347)*Cos(AoA) + (-0.058337549816940816)*Sin(AoA), -(0.2189583110739347)*Sin(AoA) + (-0.058337549816940816)*Cos(AoA), 0};
Point(133) = {(0.23208660251050173)*Cos(AoA) + (-0.05886276200289238)*Sin(AoA), -(0.23208660251050173)*Sin(AoA) + (-0.05886276200289238)*Cos(AoA), 0};
Point(134) = {(0.24547929212481429)*Cos(AoA) + (-0.05928790754632874)*Sin(AoA), -(0.24547929212481429)*Sin(AoA) + (-0.05928790754632874)*Cos(AoA), 0};
Point(135) = {(0.2591231629491423)*Cos(AoA) + (-0.05961369634129817)*Sin(AoA), -(0.2591231629491423)*Sin(AoA) + (-0.05961369634129817)*Cos(AoA), 0};
Point(136) = {(0.27300475013022657)*Cos(AoA) + (-0.05984112698974273)*Sin(AoA), -(0.27300475013022657)*Sin(AoA) + (-0.05984112698974273)*Cos(AoA), 0};
Point(137) = {(0.28711035421746367)*Cos(AoA) + (-0.059971477806986626)*Sin(AoA), -(0.28711035421746367)*Sin(AoA) + (-0.059971477806986626)*Cos(AoA), 0};
Point(138) = {(0.30142605468260975)*Cos(AoA) + (-0.06000629570105004)*Sin(AoA), -(0.30142605468260975)*Sin(AoA) + (-0.06000629570105004)*Cos(AoA), 0};
Point(139) = {(0.31593772365766093)*Cos(AoA) + (-0.05994738313552805)*Sin(AoA), -(0.31593772365766093)*Sin(AoA) + (-0.05994738313552805)*Cos(AoA), 0};
Point(140) = {(0.33063103987735426)*Cos(AoA) + (-0.059796783405095436)*Sin(AoA), -(0.33063103987735426)*Sin(AoA) + (-0.059796783405095436)*Cos(AoA), 0};
Point(141) = {(0.3454915028125263)*Cos(AoA) + (-0.05955676446829195)*Sin(AoA), -(0.3454915028125263)*Sin(AoA) + (-0.05955676446829195)*Cos(AoA), 0};
Point(142) = {(0.36050444698038536)*Cos(AoA) + (-0.059229801593930057)*Sin(AoA), -(0.36050444698038536)*Sin(AoA) + (-0.059229801593930057)*Cos(AoA), 0};
Point(143) = {(0.37565505641757263)*Cos(AoA) + (-0.058818559085144204)*Sin(AoA), -(0.37565505641757263)*Sin(AoA) + (-0.058818559085144204)*Cos(AoA), 0};
Point(144) = {(0.39092837930172863)*Cos(AoA) + (-0.058325871348717424)*Sin(AoA), -(0.39092837930172863)*Sin(AoA) + (-0.058325871348717424)*Cos(AoA), 0};
Point(145) = {(0.40630934270713764)*Cos(AoA) + (-0.05775472357689038)*Sin(AoA), -(0.40630934270713764)*Sin(AoA) + (-0.05775472357689038)*Cos(AoA), 0};
Point(146) = {(0.4217827674798845)*Cos(AoA) + (-0.05710823230446014)*Sin(AoA), -(0.4217827674798845)*Sin(AoA) + (-0.05710823230446014)*Cos(AoA), 0};
Point(147) = {(0.43733338321784787)*Cos(AoA) + (-0.0563896260957385)*Sin(AoA), -(0.43733338321784787)*Sin(AoA) + (-0.0563896260957385)*Cos(AoA), 0};
Point(148) = {(0.45294584334074284)*Cos(AoA) + (-0.05560222660406582)*Sin(AoA), -(0.45294584334074284)*Sin(AoA) + (-0.05560222660406582)*Cos(AoA), 0};
Point(149) = {(0.46860474023534326)*Cos(AoA) + (-0.054749430231301445)*Sin(AoA), -(0.46860474023534326)*Sin(AoA) + (-0.054749430231301445)*Cos(AoA), 0};
Point(150) = {(0.4842946204609358)*Cos(AoA) + (-0.05383469059634053)*Sin(AoA), -(0.4842946204609358)*Sin(AoA) + (-0.05383469059634053)*Cos(AoA), 0};
Point(151) = {(0.49999999999999994)*Cos(AoA) + (-0.05286150200057158)*Sin(AoA), -(0.49999999999999994)*Sin(AoA) + (-0.05286150200057158)*Cos(AoA), 0};
Point(152) = {(0.5157053795390641)*Cos(AoA) + (-0.05183338405467553)*Sin(AoA), -(0.5157053795390641)*Sin(AoA) + (-0.05183338405467553)*Cos(AoA), 0};
Point(153) = {(0.5313952597646567)*Cos(AoA) + (-0.05075386760567813)*Sin(AoA), -(0.5313952597646567)*Sin(AoA) + (-0.05075386760567813)*Cos(AoA), 0};
Point(154) = {(0.547054156659257)*Cos(AoA) + (-0.049626482076146096)*Sin(AoA), -(0.547054156659257)*Sin(AoA) + (-0.049626482076146096)*Cos(AoA), 0};
Point(155) = {(0.5626666167821521)*Cos(AoA) + (-0.04845474429931569)*Sin(AoA), -(0.5626666167821521)*Sin(AoA) + (-0.04845474429931569)*Cos(AoA), 0};
Point(156) = {(0.5782172325201154)*Cos(AoA) + (-0.04724214890522447)*Sin(AoA), -(0.5782172325201154)*Sin(AoA) + (-0.04724214890522447)*Cos(AoA), 0};
Point(157) = {(0.5936906572928623)*Cos(AoA) + (-0.04599216028405789)*Sin(AoA), -(0.5936906572928623)*Sin(AoA) + (-0.04599216028405789)*Cos(AoA), 0};
Point(158) = {(0.6090716206982713)*Cos(AoA) + (-0.04470820612438292)*Sin(AoA), -(0.6090716206982713)*Sin(AoA) + (-0.04470820612438292)*Cos(AoA), 0};
Point(159) = {(0.6243449435824273)*Cos(AoA) + (-0.043393672496179515)*Sin(AoA), -(0.6243449435824273)*Sin(AoA) + (-0.043393672496179515)*Cos(AoA), 0};
Point(160) = {(0.6394955530196146)*Cos(AoA) + (-0.042051900422034084)*Sin(AoA), -(0.6394955530196146)*Sin(AoA) + (-0.042051900422034084)*Cos(AoA), 0};
Point(161) = {(0.6545084971874737)*Cos(AoA) + (-0.04068618385493764)*Sin(AoA), -(0.6545084971874737)*Sin(AoA) + (-0.04068618385493764)*Cos(AoA), 0};
Point(162) = {(0.6693689601226457)*Cos(AoA) + (-0.03929976895821889)*Sin(AoA), -(0.6693689601226457)*Sin(AoA) + (-0.03929976895821889)*Cos(AoA), 0};
Point(163) = {(0.684062276342339)*Cos(AoA) + (-0.03789585456257945)*Sin(AoA), -(0.684062276342339)*Sin(AoA) + (-0.03789585456257945)*Cos(AoA), 0};
Point(164) = {(0.6985739453173903)*Cos(AoA) + (-0.03647759365729001)*Sin(AoA), -(0.6985739453173903)*Sin(AoA) + (-0.03647759365729001)*Cos(AoA), 0};
Point(165) = {(0.7128896457825363)*Cos(AoA) + (-0.03504809575760436)*Sin(AoA), -(0.7128896457825363)*Sin(AoA) + (-0.03504809575760436)*Cos(AoA), 0};
Point(166) = {(0.7269952498697734)*Cos(AoA) + (-0.0336104299785611)*Sin(AoA), -(0.7269952498697734)*Sin(AoA) + (-0.0336104299785611)*Cos(AoA), 0};
Point(167) = {(0.7408768370508575)*Cos(AoA) + (-0.032167628636715184)*Sin(AoA), -(0.7408768370508575)*Sin(AoA) + (-0.032167628636715184)*Cos(AoA), 0};
Point(168) = {(0.7545207078751857)*Cos(AoA) + (-0.030722691196082192)*Sin(AoA), -(0.7545207078751857)*Sin(AoA) + (-0.030722691196082192)*Cos(AoA), 0};
Point(169) = {(0.7679133974894983)*Cos(AoA) + (-0.029278588372709753)*Sin(AoA), -(0.7679133974894983)*Sin(AoA) + (-0.029278588372709753)*Cos(AoA), 0};
Point(170) = {(0.7810416889260654)*Cos(AoA) + (-0.027838266213813165)*Sin(AoA), -(0.7810416889260654)*Sin(AoA) + (-0.027838266213813165)*Cos(AoA), 0};
Point(171) = {(0.7938926261462365)*Cos(AoA) + (-0.026404649972245096)*Sin(AoA), -(0.7938926261462365)*Sin(AoA) + (-0.026404649972245096)*Cos(AoA), 0};
Point(172) = {(0.8064535268264881)*Cos(AoA) + (-0.02498064760508269)*Sin(AoA), -(0.8064535268264881)*Sin(AoA) + (-0.02498064760508269)*Cos(AoA), 0};
Point(173) = {(0.8187119948743449)*Cos(AoA) + (-0.02356915273614531)*Sin(AoA), -(0.8187119948743449)*Sin(AoA) + (-0.02356915273614531)*Cos(AoA), 0};
Point(174) = {(0.8306559326618259)*Cos(AoA) + (-0.022173046936058448)*Sin(AoA), -(0.8306559326618259)*Sin(AoA) + (-0.022173046936058448)*Cos(AoA), 0};
Point(175) = {(0.8422735529643444)*Cos(AoA) + (-0.02079520118979815)*Sin(AoA), -(0.8422735529643444)*Sin(AoA) + (-0.02079520118979815)*Cos(AoA), 0};
Point(176) = {(0.8535533905932737)*Cos(AoA) + (-0.019438476440169234)*Sin(AoA), -(0.8535533905932737)*Sin(AoA) + (-0.019438476440169234)*Cos(AoA), 0};
Point(177) = {(0.8644843137107057)*Cos(AoA) + (-0.018105723116045153)*Sin(AoA), -(0.8644843137107057)*Sin(AoA) + (-0.018105723116045153)*Cos(AoA), 0};
Point(178) = {(0.8750555348152298)*Cos(AoA) + (-0.016799779576059572)*Sin(AoA), -(0.8750555348152298)*Sin(AoA) + (-0.016799779576059572)*Cos(AoA), 0};
Point(179) = {(0.8852566213878945)*Cos(AoA) + (-0.015523469421390866)*Sin(AoA), -(0.8852566213878945)*Sin(AoA) + (-0.015523469421390866)*Cos(AoA), 0};
Point(180) = {(0.8950775061878452)*Cos(AoA) + (-0.014279597654915509)*Sin(AoA), -(0.8950775061878452)*Sin(AoA) + (-0.014279597654915509)*Cos(AoA), 0};
Point(181) = {(0.9045084971874737)*Cos(AoA) + (-0.013070945687907858)*Sin(AoA), -(0.9045084971874737)*Sin(AoA) + (-0.013070945687907858)*Cos(AoA), 0};
Point(182) = {(0.9135402871372809)*Cos(AoA) + (-0.011900265219204977)*Sin(AoA), -(0.9135402871372809)*Sin(AoA) + (-0.011900265219204977)*Cos(AoA), 0};
Point(183) = {(0.9221639627510075)*Cos(AoA) + (-0.010770271034939946)*Sin(AoA), -(0.9221639627510075)*Sin(AoA) + (-0.010770271034939946)*Cos(AoA), 0};
Point(184) = {(0.9303710135019718)*Cos(AoA) + (-0.00968363279915308)*Sin(AoA), -(0.9303710135019718)*Sin(AoA) + (-0.00968363279915308)*Cos(AoA), 0};
Point(185) = {(0.9381533400219317)*Cos(AoA) + (-0.00864296592645628)*Sin(AoA), -(0.9381533400219317)*Sin(AoA) + (-0.00864296592645628)*Cos(AoA), 0};
Point(186) = {(0.9455032620941839)*Cos(AoA) + (-0.007650821647081446)*Sin(AoA), -(0.9455032620941839)*Sin(AoA) + (-0.007650821647081446)*Cos(AoA), 0};
Point(187) = {(0.9524135262330097)*Cos(AoA) + (-0.006709676391771171)*Sin(AoA), -(0.9524135262330097)*Sin(AoA) + (-0.006709676391771171)*Cos(AoA), 0};
Point(188) = {(0.9588773128419905)*Cos(AoA) + (-0.005821920638777595)*Sin(AoA), -(0.9588773128419905)*Sin(AoA) + (-0.005821920638777595)*Cos(AoA), 0};
Point(189) = {(0.9648882429441257)*Cos(AoA) + (-0.004989847377476505)*Sin(AoA), -(0.9648882429441257)*Sin(AoA) + (-0.004989847377476505)*Cos(AoA), 0};
Point(190) = {(0.9704403844771128)*Cos(AoA) + (-0.004215640352576316)*Sin(AoA), -(0.9704403844771128)*Sin(AoA) + (-0.004215640352576316)*Cos(AoA), 0};
Point(191) = {(0.9755282581475768)*Cos(AoA) + (-0.003501362259450333)*Sin(AoA), -(0.9755282581475768)*Sin(AoA) + (-0.003501362259450333)*Cos(AoA), 0};
Point(192) = {(0.9801468428384714)*Cos(AoA) + (-0.00284894306464101)*Sin(AoA), -(0.9801468428384714)*Sin(AoA) + (-0.00284894306464101)*Cos(AoA), 0};
Point(193) = {(0.9842915805643155)*Cos(AoA) + (-0.0022601686260314974)*Sin(AoA), -(0.9842915805643155)*Sin(AoA) + (-0.0022601686260314974)*Cos(AoA), 0};
Point(194) = {(0.9879583809693737)*Cos(AoA) + (-0.0017366697845421024)*Sin(AoA), -(0.9879583809693737)*Sin(AoA) + (-0.0017366697845421024)*Cos(AoA), 0};
Point(195) = {(0.9911436253643444)*Cos(AoA) + (-0.0012799120935556934)*Sin(AoA), -(0.9911436253643444)*Sin(AoA) + (-0.0012799120935556934)*Cos(AoA), 0};
Point(196) = {(0.9938441702975689)*Cos(AoA) + (-0.0008911863437026684)*Sin(AoA), -(0.9938441702975689)*Sin(AoA) + (-0.0008911863437026684)*Cos(AoA), 0};
Point(197) = {(0.9960573506572389)*Cos(AoA) + (-0.0005716000292991741)*Sin(AoA), -(0.9960573506572389)*Sin(AoA) + (-0.0005716000292991741)*Cos(AoA), 0};
Point(198) = {(0.99778098230154)*Cos(AoA) + (-0.00032206988884175836)*Sin(AoA), -(0.99778098230154)*Sin(AoA) + (-0.00032206988884175836)*Cos(AoA), 0};
Point(199) = {(0.9990133642141358)*Cos(AoA) + (-0.00014331563575323001)*Sin(AoA), -(0.9990133642141358)*Sin(AoA) + (-0.00014331563575323001)*Cos(AoA), 0};
Point(200) = {(0.9997532801828658)*Cos(AoA) + (-3.585497734286125e-5)*Sin(AoA), -(0.9997532801828658)*Sin(AoA) + (-3.585497734286125e-5)*Cos(AoA), 0};
Spline(1) = {1:84};
Spline(2) = {84:118};
Spline(3) = {118:200, 1};
// The leading-edge spline, split at the leading edge (point 101): le_top from point 84, le_bottom to point 118
af_le[] = BooleanFragments{ Curve{2}; Delete; }{ Point{101}; Delete; };
af_b[] = Abs(Boundary{ Curve{af_le[0]}; });
If (af_b[0] == 84 || af_b[1] == 84)
  le_top = af_le[0]; le_bottom = af_le[1];
Else
  le_top = af_le[1]; le_bottom = af_le[0];
EndIf
af_b[] = Abs(Boundary{ Curve{le_top}; });
If (af_b[0] != 84)
  le_top = -le_top;
EndIf
af_b[] = Abs(Boundary{ Curve{le_bottom}; });
If (af_b[0] != 101)
  le_bottom = -le_bottom;
EndIf

// ---- Blocks
Point(201) = {0, Y_limits, 0};
Point(202) = {0, -Y_limits, 0};
Point(203) = {chord, Y_limits, 0};
Point(204) = {chord, -Y_limits, 0};
Point(205) = {L, Y_limits, 0};
Point(206) = {L, -Y_limits, 0};
Point(207) = {L, L/chord*(-(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA)), 0};
Point(208) = {0, 0, 0};
Point(209) = {Refinement_offset*Sin(AoA), Refinement_offset*Cos(AoA), 0};
Point(210) = {-Refinement_offset*Sin(AoA), -Refinement_offset*Cos(AoA), 0};
Point(211) = {chord*Cos(AoA), chord/chord*(-(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA)) + Refinement_offset, 0};
Point(212) = {chord*Cos(AoA), chord/chord*(-(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA)) - Refinement_offset, 0};
Point(213) = {L, L/chord*(-(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA)) + Refinement_offset, 0};
Point(214) = {L, L/chord*(-(1.0)*Sin(AoA) + (-1.6653345369377347e-17)*Cos(AoA)) - Refinement_offset, 0};
Circle(6) = {202, 208, 201};
Circle(7) = {210, 208, 209};
Line(8) = {201, 203};
Line(9) = {209, 211};
Line(10) = {202, 204};
Line(11) = {210, 212};
Line(12) = {203, 205};
Line(13) = {211, 213};
Line(14) = {1, 207};
Line(15) = {212, 214};
Line(16) = {204, 206};
Line(17) = {84, 209};
Line(18) = {118, 210};
Line(19) = {1, 211};
Line(20) = {1, 212};
Line(21) = {207, 213};
Line(22) = {207, 214};
Line(23) = {209, 201};
Line(24) = {210, 202};
Line(25) = {211, 203};
Line(26) = {212, 204};
Line(27) = {213, 205};
Line(28) = {214, 206};
loop1 = newcl; Curve Loop(loop1) = {-23, -7, 24, 6};
Plane Surface(1) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {8, -25, -9, 23};
Plane Surface(2) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {10, -26, -11, 24};
Plane Surface(3) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {12, -27, -13, 25};
Plane Surface(4) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {16, -28, -15, 26};
Plane Surface(5) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {-17, le_top, le_bottom, 18, 7};
Plane Surface(6) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {9, -19, 1, 17};
Plane Surface(7) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {11, -20, -3, 18};
Plane Surface(8) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {13, -21, -14, 19};
Plane Surface(9) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {15, -22, -14, 20};
Plane Surface(10) = {loop1};

// ---- Node distributions
Transfinite Curve {6, 7} = N_inlet Using Progression 1;
// The N_inlet nodes of the leading-edge spline, shared by length between its halves
If (N_inlet < 3)
  Error("AirfoilGmsh: N_inlet = %g: the leading-edge spline is split at the leading edge, so it needs at least 3 nodes", N_inlet);
EndIf
N_le_top_ = Max(2, Min(N_inlet - 1, Round((N_inlet - 1)*0.5) + 1));
N_le_top = N_le_top_;
N_le_bottom = N_inlet - N_le_top_ + 1;
Transfinite Curve {le_top} = N_le_top Using Progression 1;
Transfinite Curve {le_bottom} = N_le_bottom Using Progression 1;
Transfinite Curve {8, 9, 1} = N_airfoil_top Using Progression 1;
Transfinite Curve {10, 11, 3} = N_airfoil_bottom Using Progression 1;
Transfinite Curve {17, 18, 19, 20, 21, 22} = N_refinement Using Progression P_refinement;
Transfinite Curve {23, 24, 25, 26, 27, 28} = N_vertical Using Progression P_vertical;
Transfinite Curve {12, 13, 14, 15, 16} = N_shear Using Progression P_shear;
Transfinite Surface {1};
Transfinite Surface {2};
Transfinite Surface {3};
Transfinite Surface {4};
Transfinite Surface {5};
Transfinite Surface {6} = {209, 84, 118, 210};
Transfinite Surface {7};
Transfinite Surface {8};
Transfinite Surface {9};
Transfinite Surface {10};
Recombine Surface {1, 2, 3, 4, 5, 6, 7, 8, 9, 10};

// ---- Physical groups
// The boundary curves are sorted by bounding box: inside the box of the airfoil curves is the airfoil,
// at x = L the outlet, at y = ±Y_limits the limits, and the rest is the inlet
bnd_tol = 1e-3*chord;
bnd_af[] = {1, Abs(le_top), Abs(le_bottom), 3};
bnd_box[] = BoundingBox Curve{Abs(bnd_af[0])};
For bnd_i In {1:#bnd_af[]-1}
  bnd_bb[] = BoundingBox Curve{Abs(bnd_af[bnd_i])};
  bnd_box[0] = Min(bnd_box[0], bnd_bb[0]);
  bnd_box[1] = Min(bnd_box[1], bnd_bb[1]);
  bnd_box[3] = Max(bnd_box[3], bnd_bb[3]);
  bnd_box[4] = Max(bnd_box[4], bnd_bb[4]);
EndFor
bnd_all[] = Abs(CombinedBoundary{ Surface{:}; });
bnd_c_airfoil[] = {}; bnd_c_limits[] = {}; bnd_c_inlet[] = {}; bnd_c_outlet[] = {};
For bnd_i In {0:#bnd_all[]-1}
  bnd_bb[] = BoundingBox Curve{bnd_all[bnd_i]};
  If (bnd_bb[0] > bnd_box[0] - bnd_tol && bnd_bb[3] < bnd_box[3] + bnd_tol && bnd_bb[1] > bnd_box[1] - bnd_tol && bnd_bb[4] < bnd_box[4] + bnd_tol)
    bnd_c_airfoil[] += bnd_all[bnd_i];
  ElseIf (bnd_bb[0] > L - bnd_tol)
    bnd_c_outlet[] += bnd_all[bnd_i];
  ElseIf (bnd_bb[1] > Y_limits - bnd_tol || bnd_bb[4] < -Y_limits + bnd_tol)
    bnd_c_limits[] += bnd_all[bnd_i];
  Else
    bnd_c_inlet[] += bnd_all[bnd_i];
  EndIf
EndFor
If (#bnd_c_airfoil[] == 0 || #bnd_c_limits[] == 0 || #bnd_c_inlet[] == 0 || #bnd_c_outlet[] == 0)
  Error("AirfoilGmsh: a boundary group is empty: the far field or the airfoil was not found");
EndIf
// Lower dimensions: each curve and point goes to the first of airfoil, limits, inlet, outlet that it bounds
bnd_cf_airfoil[] = bnd_c_airfoil[];
bnd_cf_limits[] = bnd_c_limits[];
bnd_cf_inlet[] = bnd_c_inlet[];
bnd_cf_outlet[] = bnd_c_outlet[];
bnd_pf_airfoil[] = Unique(Abs(Boundary{ Curve{bnd_cf_airfoil[]}; }));
bnd_p_airfoil[] = bnd_pf_airfoil[];
bnd_pf_limits[] = Unique(Abs(Boundary{ Curve{bnd_cf_limits[]}; }));
bnd_p_limits[] = bnd_pf_limits[];
bnd_p_limits[] -= bnd_pf_airfoil[];
bnd_pf_inlet[] = Unique(Abs(Boundary{ Curve{bnd_cf_inlet[]}; }));
bnd_p_inlet[] = bnd_pf_inlet[];
bnd_p_inlet[] -= bnd_pf_airfoil[];
bnd_p_inlet[] -= bnd_pf_limits[];
bnd_pf_outlet[] = Unique(Abs(Boundary{ Curve{bnd_cf_outlet[]}; }));
bnd_p_outlet[] = bnd_pf_outlet[];
bnd_p_outlet[] -= bnd_pf_airfoil[];
bnd_p_outlet[] -= bnd_pf_limits[];
bnd_p_outlet[] -= bnd_pf_inlet[];
Physical Surface("fluid", 100) = {Surface{:}};
Physical Curve("airfoil", 1) = {bnd_c_airfoil[]};
If (#bnd_p_airfoil[] > 0)
  Physical Point("airfoil", 1) = {bnd_p_airfoil[]};
EndIf
Physical Curve("limits", 4) = {bnd_c_limits[]};
If (#bnd_p_limits[] > 0)
  Physical Point("limits", 4) = {bnd_p_limits[]};
EndIf
Physical Curve("inlet", 2) = {bnd_c_inlet[]};
If (#bnd_p_inlet[] > 0)
  Physical Point("inlet", 2) = {bnd_p_inlet[]};
EndIf
Physical Curve("outlet", 3) = {bnd_c_outlet[]};
If (#bnd_p_outlet[] > 0)
  Physical Point("outlet", 3) = {bnd_p_outlet[]};
EndIf
// The sides of the airfoil: in airfoil too, split at the leading edge (the LE point is in both)
Physical Curve("airfoil_top", 7) = {1, Abs(le_top)};
Physical Point("airfoil_top", 7) = {Unique(Abs(Boundary{ Curve{1, Abs(le_top)}; }))};
Physical Curve("airfoil_bottom", 8) = {Abs(le_bottom), 3};
Physical Point("airfoil_bottom", 8) = {Unique(Abs(Boundary{ Curve{Abs(le_bottom), 3}; }))};
