SetFactory("OpenCASCADE");
// AirfoilGmsh: hybrid mesh of sd7003s: 2D, quadrilaterals, straight inlet, boundary layer: structured band, upstream box with a structured strip.
// Written by AirfoilGmsh.create_geofile. The parameters below can be changed in the Gmsh GUI (Parameters/...).

// ---- Parameters (lengths in chords)
AoA_deg = DefineNumber[ 4.0, Name "Parameters/AoA" ];   // angle of attack in degrees; the free stream is along +x
AoA = AoA_deg*Pi/180;
chord = 1.0;
L = DefineNumber[ 6.0, Name "Parameters/L" ];   // outlet x = L
X_inlet = DefineNumber[ -3.0, Name "Parameters/X_inlet" ];   // inlet x = X_inlet
Y_limits = DefineNumber[ 2.0, Name "Parameters/Y_limits" ];   // limits y = ±Y_limits
N_airfoil_top = DefineNumber[ 60, Name "Parameters/N_airfoil_top" ];   // nodes on the upper surface, x = 0.07 to the trailing edge
N_airfoil_bottom = DefineNumber[ 40, Name "Parameters/N_airfoil_bottom" ];   // nodes on the lower surface
Refinement_offset = DefineNumber[ 0.02, Name "Parameters/Refinement_offset" ];   // boundary-layer thickness
N_refinement = DefineNumber[ 10, Name "Parameters/N_refinement" ];   // nodes across it
P_refinement = DefineNumber[ 1.2, Name "Parameters/P_refinement" ];   // growth ratio across it, from the wall
Size_farfield = DefineNumber[ 0.8, Name "Parameters/Size_farfield" ];   // element size away from the airfoil and the boxes
Size_wake = DefineNumber[ 0.08, Name "Parameters/Size_wake" ];   // element size in the wake box
Wake_length = DefineNumber[ 2.0, Name "Parameters/Wake_length" ];   // wake box: from the trailing edge downstream
Wake_width = DefineNumber[ 0.15, Name "Parameters/Wake_width" ];   // wake box: half-height
Size_upstream = DefineNumber[ 0.08, Name "Parameters/Size_upstream" ];   // element size in the upstream box
Upstream_length = DefineNumber[ 3.0, Name "Parameters/Upstream_length" ];   // upstream box: from the leading edge upstream
Upstream_width = DefineNumber[ 0.3, Name "Parameters/Upstream_width" ];   // upstream box: half-height
Upstream_gap = DefineNumber[ 0.5, Name "Parameters/Upstream_gap" ];   // the upstream strip ends this far ahead of the leading edge
Strip_length = DefineNumber[ 0.5, Name "Parameters/Strip_length" ];   // length of the wake strip of the band

// ---- Airfoil
Point(1) = {(1.0)*Cos(AoA) + (0.0)*Sin(AoA), -(1.0)*Sin(AoA) + (0.0)*Cos(AoA), 0};
Point(2) = {(0.99681)*Cos(AoA) + (0.00031)*Sin(AoA), -(0.99681)*Sin(AoA) + (0.00031)*Cos(AoA), 0};
Point(3) = {(0.98745)*Cos(AoA) + (0.00132)*Sin(AoA), -(0.98745)*Sin(AoA) + (0.00132)*Cos(AoA), 0};
Point(4) = {(0.97235)*Cos(AoA) + (0.0031)*Sin(AoA), -(0.97235)*Sin(AoA) + (0.0031)*Cos(AoA), 0};
Point(5) = {(0.95193)*Cos(AoA) + (0.00547)*Sin(AoA), -(0.95193)*Sin(AoA) + (0.00547)*Cos(AoA), 0};
Point(6) = {(0.92639)*Cos(AoA) + (0.00824)*Sin(AoA), -(0.92639)*Sin(AoA) + (0.00824)*Cos(AoA), 0};
Point(7) = {(0.896)*Cos(AoA) + (0.01139)*Sin(AoA), -(0.896)*Sin(AoA) + (0.01139)*Cos(AoA), 0};
Point(8) = {(0.86112)*Cos(AoA) + (0.01494)*Sin(AoA), -(0.86112)*Sin(AoA) + (0.01494)*Cos(AoA), 0};
Point(9) = {(0.82224)*Cos(AoA) + (0.01884)*Sin(AoA), -(0.82224)*Sin(AoA) + (0.01884)*Cos(AoA), 0};
Point(10) = {(0.77985)*Cos(AoA) + (0.02304)*Sin(AoA), -(0.77985)*Sin(AoA) + (0.02304)*Cos(AoA), 0};
Point(11) = {(0.73449)*Cos(AoA) + (0.02744)*Sin(AoA), -(0.73449)*Sin(AoA) + (0.02744)*Cos(AoA), 0};
Point(12) = {(0.68673)*Cos(AoA) + (0.03197)*Sin(AoA), -(0.68673)*Sin(AoA) + (0.03197)*Cos(AoA), 0};
Point(13) = {(0.63717)*Cos(AoA) + (0.03649)*Sin(AoA), -(0.63717)*Sin(AoA) + (0.03649)*Cos(AoA), 0};
Point(14) = {(0.58641)*Cos(AoA) + (0.04086)*Sin(AoA), -(0.58641)*Sin(AoA) + (0.04086)*Cos(AoA), 0};
Point(15) = {(0.53499)*Cos(AoA) + (0.04494)*Sin(AoA), -(0.53499)*Sin(AoA) + (0.04494)*Cos(AoA), 0};
Point(16) = {(0.4835)*Cos(AoA) + (0.04859)*Sin(AoA), -(0.4835)*Sin(AoA) + (0.04859)*Cos(AoA), 0};
Point(17) = {(0.43249)*Cos(AoA) + (0.05171)*Sin(AoA), -(0.43249)*Sin(AoA) + (0.05171)*Cos(AoA), 0};
Point(18) = {(0.3825)*Cos(AoA) + (0.05415)*Sin(AoA), -(0.3825)*Sin(AoA) + (0.05415)*Cos(AoA), 0};
Point(19) = {(0.33405)*Cos(AoA) + (0.05581)*Sin(AoA), -(0.33405)*Sin(AoA) + (0.05581)*Cos(AoA), 0};
Point(20) = {(0.2876)*Cos(AoA) + (0.05658)*Sin(AoA), -(0.2876)*Sin(AoA) + (0.05658)*Cos(AoA), 0};
Point(21) = {(0.24358)*Cos(AoA) + (0.05639)*Sin(AoA), -(0.24358)*Sin(AoA) + (0.05639)*Cos(AoA), 0};
Point(22) = {(0.2024)*Cos(AoA) + (0.05518)*Sin(AoA), -(0.2024)*Sin(AoA) + (0.05518)*Cos(AoA), 0};
Point(23) = {(0.16442)*Cos(AoA) + (0.05292)*Sin(AoA), -(0.16442)*Sin(AoA) + (0.05292)*Cos(AoA), 0};
Point(24) = {(0.12993)*Cos(AoA) + (0.04961)*Sin(AoA), -(0.12993)*Sin(AoA) + (0.04961)*Cos(AoA), 0};
Point(25) = {(0.09921)*Cos(AoA) + (0.04526)*Sin(AoA), -(0.09921)*Sin(AoA) + (0.04526)*Cos(AoA), 0};
Point(26) = {(0.07244)*Cos(AoA) + (0.03993)*Sin(AoA), -(0.07244)*Sin(AoA) + (0.03993)*Cos(AoA), 0};
Point(27) = {(0.04978)*Cos(AoA) + (0.03372)*Sin(AoA), -(0.04978)*Sin(AoA) + (0.03372)*Cos(AoA), 0};
Point(28) = {(0.0313)*Cos(AoA) + (0.02677)*Sin(AoA), -(0.0313)*Sin(AoA) + (0.02677)*Cos(AoA), 0};
Point(29) = {(0.01702)*Cos(AoA) + (0.01932)*Sin(AoA), -(0.01702)*Sin(AoA) + (0.01932)*Cos(AoA), 0};
Point(30) = {(0.00697)*Cos(AoA) + (0.01172)*Sin(AoA), -(0.00697)*Sin(AoA) + (0.01172)*Cos(AoA), 0};
Point(31) = {(0.00127)*Cos(AoA) + (0.00438)*Sin(AoA), -(0.00127)*Sin(AoA) + (0.00438)*Cos(AoA), 0};
Point(32) = {(0.00025)*Cos(AoA) + (-0.00186)*Sin(AoA), -(0.00025)*Sin(AoA) + (-0.00186)*Cos(AoA), 0};
Point(33) = {(0.00457)*Cos(AoA) + (-0.00741)*Sin(AoA), -(0.00457)*Sin(AoA) + (-0.00741)*Cos(AoA), 0};
Point(34) = {(0.01408)*Cos(AoA) + (-0.01285)*Sin(AoA), -(0.01408)*Sin(AoA) + (-0.01285)*Cos(AoA), 0};
Point(35) = {(0.02839)*Cos(AoA) + (-0.01759)*Sin(AoA), -(0.02839)*Sin(AoA) + (-0.01759)*Cos(AoA), 0};
Point(36) = {(0.04763)*Cos(AoA) + (-0.02141)*Sin(AoA), -(0.04763)*Sin(AoA) + (-0.02141)*Cos(AoA), 0};
Point(37) = {(0.07182)*Cos(AoA) + (-0.02438)*Sin(AoA), -(0.07182)*Sin(AoA) + (-0.02438)*Cos(AoA), 0};
Point(38) = {(0.10073)*Cos(AoA) + (-0.0266)*Sin(AoA), -(0.10073)*Sin(AoA) + (-0.0266)*Cos(AoA), 0};
Point(39) = {(0.13407)*Cos(AoA) + (-0.02809)*Sin(AoA), -(0.13407)*Sin(AoA) + (-0.02809)*Cos(AoA), 0};
Point(40) = {(0.1715)*Cos(AoA) + (-0.02888)*Sin(AoA), -(0.1715)*Sin(AoA) + (-0.02888)*Cos(AoA), 0};
Point(41) = {(0.21268)*Cos(AoA) + (-0.029)*Sin(AoA), -(0.21268)*Sin(AoA) + (-0.029)*Cos(AoA), 0};
Point(42) = {(0.25719)*Cos(AoA) + (-0.02852)*Sin(AoA), -(0.25719)*Sin(AoA) + (-0.02852)*Cos(AoA), 0};
Point(43) = {(0.30456)*Cos(AoA) + (-0.02752)*Sin(AoA), -(0.30456)*Sin(AoA) + (-0.02752)*Cos(AoA), 0};
Point(44) = {(0.35426)*Cos(AoA) + (-0.02608)*Sin(AoA), -(0.35426)*Sin(AoA) + (-0.02608)*Cos(AoA), 0};
Point(45) = {(0.40572)*Cos(AoA) + (-0.02428)*Sin(AoA), -(0.40572)*Sin(AoA) + (-0.02428)*Cos(AoA), 0};
Point(46) = {(0.45837)*Cos(AoA) + (-0.02217)*Sin(AoA), -(0.45837)*Sin(AoA) + (-0.02217)*Cos(AoA), 0};
Point(47) = {(0.51161)*Cos(AoA) + (-0.0198)*Sin(AoA), -(0.51161)*Sin(AoA) + (-0.0198)*Cos(AoA), 0};
Point(48) = {(0.56484)*Cos(AoA) + (-0.01723)*Sin(AoA), -(0.56484)*Sin(AoA) + (-0.01723)*Cos(AoA), 0};
Point(49) = {(0.61748)*Cos(AoA) + (-0.0145)*Sin(AoA), -(0.61748)*Sin(AoA) + (-0.0145)*Cos(AoA), 0};
Point(50) = {(0.66898)*Cos(AoA) + (-0.01167)*Sin(AoA), -(0.66898)*Sin(AoA) + (-0.01167)*Cos(AoA), 0};
Point(51) = {(0.71883)*Cos(AoA) + (-0.00887)*Sin(AoA), -(0.71883)*Sin(AoA) + (-0.00887)*Cos(AoA), 0};
Point(52) = {(0.76644)*Cos(AoA) + (-0.00628)*Sin(AoA), -(0.76644)*Sin(AoA) + (-0.00628)*Cos(AoA), 0};
Point(53) = {(0.81118)*Cos(AoA) + (-0.00403)*Sin(AoA), -(0.81118)*Sin(AoA) + (-0.00403)*Cos(AoA), 0};
Point(54) = {(0.85241)*Cos(AoA) + (-0.0022)*Sin(AoA), -(0.85241)*Sin(AoA) + (-0.0022)*Cos(AoA), 0};
Point(55) = {(0.88957)*Cos(AoA) + (-0.00082)*Sin(AoA), -(0.88957)*Sin(AoA) + (-0.00082)*Cos(AoA), 0};
Point(56) = {(0.9221)*Cos(AoA) + (8.0e-5)*Sin(AoA), -(0.9221)*Sin(AoA) + (8.0e-5)*Cos(AoA), 0};
Point(57) = {(0.94952)*Cos(AoA) + (0.00052)*Sin(AoA), -(0.94952)*Sin(AoA) + (0.00052)*Cos(AoA), 0};
Point(58) = {(0.97134)*Cos(AoA) + (0.00057)*Sin(AoA), -(0.97134)*Sin(AoA) + (0.00057)*Cos(AoA), 0};
Point(59) = {(0.98718)*Cos(AoA) + (0.00037)*Sin(AoA), -(0.98718)*Sin(AoA) + (0.00037)*Cos(AoA), 0};
Spline(1) = {1:26};
Spline(2) = {26:37};
Spline(3) = {37:59, 1};
// The leading-edge spline, split at the leading edge (point 32): le_top from point 26, le_bottom to point 37
af_le[] = BooleanFragments{ Curve{2}; Delete; }{ Point{32}; Delete; };
af_b[] = Abs(Boundary{ Curve{af_le[0]}; });
If (af_b[0] == 26 || af_b[1] == 26)
  le_top = af_le[0]; le_bottom = af_le[1];
Else
  le_top = af_le[1]; le_bottom = af_le[0];
EndIf
af_b[] = Abs(Boundary{ Curve{le_top}; });
If (af_b[0] != 26)
  le_top = -le_top;
EndIf
af_b[] = Abs(Boundary{ Curve{le_bottom}; });
If (af_b[0] != 32)
  le_bottom = -le_bottom;
EndIf
x_TE = (1.0)*Cos(AoA) + (0.0)*Sin(AoA);
y_TE = -(1.0)*Sin(AoA) + (0.0)*Cos(AoA);
x_LE = (0.00025)*Cos(AoA) + (-0.00186)*Sin(AoA);
y_LE = -(0.00025)*Sin(AoA) + (-0.00186)*Cos(AoA);
// The upstream strip, y_up_bot < y < y_up_top, from the inlet to x = x_up_cap
y_up_bot = y_LE - Upstream_width*chord;
y_up_top = y_LE + Upstream_width*chord;
x_up_cap = x_LE - Upstream_gap*chord;

// ---- Far field
Point(60) = {X_inlet, Y_limits, 0};
Point(61) = {X_inlet, -Y_limits, 0};
Point(62) = {L, Y_limits, 0};
Point(63) = {L, -Y_limits, 0};
Point(64) = {X_inlet, y_up_bot, 0};
Point(65) = {X_inlet, y_up_top, 0};
Line(6) = {61, 64};
Line(7) = {64, 65};
Line(8) = {65, 60};
Line(9) = {60, 62};
Line(10) = {62, 63};
Line(11) = {63, 61};
Point(66) = {x_up_cap, y_up_bot, 0};
Point(67) = {x_up_cap, y_up_top, 0};
Line(12) = {64, 66};
Line(13) = {65, 67};
Line(14) = {66, 67};

// ---- Structured boundary layer
// A band of thickness Refinement_offset around the airfoil (transfinite, N_refinement nodes across growing by
// P_refinement from the wall), continued behind the trailing edge as a wake strip Strip_length chords long, which
// widens to square cells of 0.015 at its end; the rest of the far field is unstructured. The node counts
// below are computed by AirfoilGmsh: changing Strip_length or the airfoil nodes in the GUI does not update them.
// Leading edge, split at the nose: 26 + 24 elements, 0.000232 at the nose (5.0
// degrees per element at most); wake strip: 34 elements
Point(68) = {(0.99681 + Refinement_offset*(0.09990690810835205))*Cos(AoA) + (0.00031 + Refinement_offset*(0.9949967887949334))*Sin(AoA), -(0.99681 + Refinement_offset*(0.09990690810835205))*Sin(AoA) + (0.00031 + Refinement_offset*(0.9949967887949334))*Cos(AoA), 0};
Point(69) = {(0.98745 + Refinement_offset*(0.11308788108932642))*Cos(AoA) + (0.00132 + Refinement_offset*(0.993584989394831))*Sin(AoA), -(0.98745 + Refinement_offset*(0.11308788108932642))*Sin(AoA) + (0.00132 + Refinement_offset*(0.993584989394831))*Cos(AoA), 0};
Point(70) = {(0.97235 + Refinement_offset*(0.11819269499885006))*Cos(AoA) + (0.0031 + Refinement_offset*(0.9929906781279011))*Sin(AoA), -(0.97235 + Refinement_offset*(0.11819269499885006))*Sin(AoA) + (0.0031 + Refinement_offset*(0.9929906781279011))*Cos(AoA), 0};
Point(71) = {(0.95193 + Refinement_offset*(0.11182724696010242))*Cos(AoA) + (0.00547 + Refinement_offset*(0.9937276623086048))*Sin(AoA), -(0.95193 + Refinement_offset*(0.11182724696010242))*Sin(AoA) + (0.00547 + Refinement_offset*(0.9937276623086048))*Cos(AoA), 0};
Point(72) = {(0.92639 + Refinement_offset*(0.10484281151089106))*Cos(AoA) + (0.00824 + Refinement_offset*(0.9944888058065268))*Sin(AoA), -(0.92639 + Refinement_offset*(0.10484281151089106))*Sin(AoA) + (0.00824 + Refinement_offset*(0.9944888058065268))*Cos(AoA), 0};
Point(73) = {(0.896 + Refinement_offset*(0.10194704899656903))*Cos(AoA) + (0.01139 + Refinement_offset*(0.9947898266472628))*Sin(AoA), -(0.896 + Refinement_offset*(0.10194704899656903))*Sin(AoA) + (0.01139 + Refinement_offset*(0.9947898266472628))*Cos(AoA), 0};
Point(74) = {(0.86112 + Refinement_offset*(0.10051561259418562))*Cos(AoA) + (0.01494 + Refinement_offset*(0.9949354811367497))*Sin(AoA), -(0.86112 + Refinement_offset*(0.10051561259418562))*Sin(AoA) + (0.01494 + Refinement_offset*(0.9949354811367497))*Cos(AoA), 0};
Point(75) = {(0.82224 + Refinement_offset*(0.09926703083755424))*Cos(AoA) + (0.01884 + Refinement_offset*(0.995060830597153))*Sin(AoA), -(0.82224 + Refinement_offset*(0.09926703083755424))*Sin(AoA) + (0.01884 + Refinement_offset*(0.995060830597153))*Cos(AoA), 0};
Point(76) = {(0.77985 + Refinement_offset*(0.09766476342113395))*Cos(AoA) + (0.02304 + Refinement_offset*(0.9952193697802982))*Sin(AoA), -(0.77985 + Refinement_offset*(0.09766476342113395))*Sin(AoA) + (0.02304 + Refinement_offset*(0.9952193697802982))*Cos(AoA), 0};
Point(77) = {(0.73449 + Refinement_offset*(0.0955947464642215))*Cos(AoA) + (0.02744 + Refinement_offset*(0.9954203355610338))*Sin(AoA), -(0.73449 + Refinement_offset*(0.0955947464642215))*Sin(AoA) + (0.02744 + Refinement_offset*(0.9954203355610338))*Cos(AoA), 0};
Point(78) = {(0.68673 + Refinement_offset*(0.09291988979542748))*Cos(AoA) + (0.03197 + Refinement_offset*(0.9956735881203266))*Sin(AoA), -(0.68673 + Refinement_offset*(0.09291988979542748))*Sin(AoA) + (0.03197 + Refinement_offset*(0.9956735881203266))*Cos(AoA), 0};
Point(79) = {(0.63717 + Refinement_offset*(0.08854741121513046))*Cos(AoA) + (0.03649 + Refinement_offset*(0.9960719632471836))*Sin(AoA), -(0.63717 + Refinement_offset*(0.08854741121513046))*Sin(AoA) + (0.03649 + Refinement_offset*(0.9960719632471836))*Cos(AoA), 0};
Point(80) = {(0.58641 + Refinement_offset*(0.08274759244747482))*Cos(AoA) + (0.04086 + Refinement_offset*(0.9965705373650912))*Sin(AoA), -(0.58641 + Refinement_offset*(0.08274759244747482))*Sin(AoA) + (0.04086 + Refinement_offset*(0.9965705373650912))*Cos(AoA), 0};
Point(81) = {(0.53499 + Refinement_offset*(0.07511826218667714))*Cos(AoA) + (0.04494 + Refinement_offset*(0.9971746319908332))*Sin(AoA), -(0.53499 + Refinement_offset*(0.07511826218667714))*Sin(AoA) + (0.04494 + Refinement_offset*(0.9971746319908332))*Cos(AoA), 0};
Point(82) = {(0.4835 + Refinement_offset*(0.06620552735428363))*Cos(AoA) + (0.04859 + Refinement_offset*(0.997806007271825))*Sin(AoA), -(0.4835 + Refinement_offset*(0.06620552735428363))*Sin(AoA) + (0.04859 + Refinement_offset*(0.997806007271825))*Cos(AoA), 0};
Point(83) = {(0.43249 + Refinement_offset*(0.055293438725276346))*Cos(AoA) + (0.05171 + Refinement_offset*(0.9984701475927731))*Sin(AoA), -(0.43249 + Refinement_offset*(0.055293438725276346))*Sin(AoA) + (0.05171 + Refinement_offset*(0.9984701475927731))*Cos(AoA), 0};
Point(84) = {(0.3825 + Refinement_offset*(0.04189381211915997))*Cos(AoA) + (0.05415 + Refinement_offset*(0.9991220688715291))*Sin(AoA), -(0.3825 + Refinement_offset*(0.04189381211915997))*Sin(AoA) + (0.05415 + Refinement_offset*(0.9991220688715291))*Cos(AoA), 0};
Point(85) = {(0.33405 + Refinement_offset*(0.02588504192200147))*Cos(AoA) + (0.05581 + Refinement_offset*(0.9996649261651107))*Sin(AoA), -(0.33405 + Refinement_offset*(0.02588504192200147))*Sin(AoA) + (0.05581 + Refinement_offset*(0.9996649261651107))*Cos(AoA), 0};
Point(86) = {(0.2876 + Refinement_offset*(0.0066364104589097155))*Cos(AoA) + (0.05658 + Refinement_offset*(0.9999779787856435))*Sin(AoA), -(0.2876 + Refinement_offset*(0.0066364104589097155))*Sin(AoA) + (0.05658 + Refinement_offset*(0.9999779787856435))*Cos(AoA), 0};
Point(87) = {(0.24358 + Refinement_offset*(-0.01620960671479731))*Cos(AoA) + (0.05639 + Refinement_offset*(0.9998686156941579))*Sin(AoA), -(0.24358 + Refinement_offset*(-0.01620960671479731))*Sin(AoA) + (0.05639 + Refinement_offset*(0.9998686156941579))*Cos(AoA), 0};
Point(88) = {(0.2024 + Refinement_offset*(-0.043677600372424005))*Cos(AoA) + (0.05518 + Refinement_offset*(0.9990456782478501))*Sin(AoA), -(0.2024 + Refinement_offset*(-0.043677600372424005))*Sin(AoA) + (0.05518 + Refinement_offset*(0.9990456782478501))*Cos(AoA), 0};
Point(89) = {(0.16442 + Refinement_offset*(-0.07656212364590632))*Cos(AoA) + (0.05292 + Refinement_offset*(0.997064812949905))*Sin(AoA), -(0.16442 + Refinement_offset*(-0.07656212364590632))*Sin(AoA) + (0.05292 + Refinement_offset*(0.997064812949905))*Cos(AoA), 0};
Point(90) = {(0.12993 + Refinement_offset*(-0.11649655253625821))*Cos(AoA) + (0.04961 + Refinement_offset*(0.9931910960369947))*Sin(AoA), -(0.12993 + Refinement_offset*(-0.11649655253625821))*Sin(AoA) + (0.04961 + Refinement_offset*(0.9931910960369947))*Cos(AoA), 0};
Point(91) = {(0.09921 + Refinement_offset*(-0.1669912920431358))*Cos(AoA) + (0.04526 + Refinement_offset*(0.9859583705115365))*Sin(AoA), -(0.09921 + Refinement_offset*(-0.1669912920431358))*Sin(AoA) + (0.04526 + Refinement_offset*(0.9859583705115365))*Cos(AoA), 0};
Point(92) = {(0.07244 + Refinement_offset*(-0.23056900644276096))*Cos(AoA) + (0.03993 + Refinement_offset*(0.9730559764309544))*Sin(AoA), -(0.07244 + Refinement_offset*(-0.23056900644276096))*Sin(AoA) + (0.03993 + Refinement_offset*(0.9730559764309544))*Cos(AoA), 0};
Point(93) = {(0.04978 + Refinement_offset*(-0.30408788553308247))*Cos(AoA) + (0.03372 + Refinement_offset*(0.9526439827511738))*Sin(AoA), -(0.04978 + Refinement_offset*(-0.30408788553308247))*Sin(AoA) + (0.03372 + Refinement_offset*(0.9526439827511738))*Cos(AoA), 0};
Point(94) = {(0.0313 + Refinement_offset*(-0.4041579698375471))*Cos(AoA) + (0.02677 + Refinement_offset*(0.9146892015415905))*Sin(AoA), -(0.0313 + Refinement_offset*(-0.4041579698375471))*Sin(AoA) + (0.02677 + Refinement_offset*(0.9146892015415905))*Cos(AoA), 0};
Point(95) = {(0.01702 + Refinement_offset*(-0.5312205268650796))*Cos(AoA) + (0.01932 + Refinement_offset*(0.8472335875289573))*Sin(AoA), -(0.01702 + Refinement_offset*(-0.5312205268650796))*Sin(AoA) + (0.01932 + Refinement_offset*(0.8472335875289573))*Cos(AoA), 0};
Point(96) = {(0.00697 + Refinement_offset*(-0.6815426250534666))*Cos(AoA) + (0.01172 + Refinement_offset*(0.7317784160763624))*Sin(AoA), -(0.00697 + Refinement_offset*(-0.6815426250534666))*Sin(AoA) + (0.01172 + Refinement_offset*(0.7317784160763624))*Cos(AoA), 0};
Point(97) = {(0.00127 + Refinement_offset*(-0.9076076453942669))*Cos(AoA) + (0.00438 + Refinement_offset*(0.41981943978557607))*Sin(AoA), -(0.00127 + Refinement_offset*(-0.9076076453942669))*Sin(AoA) + (0.00438 + Refinement_offset*(0.41981943978557607))*Cos(AoA), 0};
Point(98) = {(0.00025 + Refinement_offset*(-0.9714262445412547))*Cos(AoA) + (-0.00186 + Refinement_offset*(-0.23734163439328224))*Sin(AoA), -(0.00025 + Refinement_offset*(-0.9714262445412547))*Sin(AoA) + (-0.00186 + Refinement_offset*(-0.23734163439328224))*Cos(AoA), 0};
Point(99) = {(0.00457 + Refinement_offset*(-0.6204780639979404))*Cos(AoA) + (-0.00741 + Refinement_offset*(-0.7842238023022305))*Sin(AoA), -(0.00457 + Refinement_offset*(-0.6204780639979404))*Sin(AoA) + (-0.00741 + Refinement_offset*(-0.7842238023022305))*Cos(AoA), 0};
Point(100) = {(0.01408 + Refinement_offset*(-0.39238196976902523))*Cos(AoA) + (-0.01285 + Refinement_offset*(-0.9198023645328272))*Sin(AoA), -(0.01408 + Refinement_offset*(-0.39238196976902523))*Sin(AoA) + (-0.01285 + Refinement_offset*(-0.9198023645328272))*Cos(AoA), 0};
Point(101) = {(0.02839 + Refinement_offset*(-0.2505837038662545))*Cos(AoA) + (-0.01759 + Refinement_offset*(-0.968094937160953))*Sin(AoA), -(0.02839 + Refinement_offset*(-0.2505837038662545))*Sin(AoA) + (-0.01759 + Refinement_offset*(-0.968094937160953))*Cos(AoA), 0};
Point(102) = {(0.04763 + Refinement_offset*(-0.1481312147318806))*Cos(AoA) + (-0.02141 + Refinement_offset*(-0.98896771596552))*Sin(AoA), -(0.04763 + Refinement_offset*(-0.1481312147318806))*Sin(AoA) + (-0.02141 + Refinement_offset*(-0.98896771596552))*Cos(AoA), 0};
Point(103) = {(0.07182 + Refinement_offset*(-0.10468605729775932))*Cos(AoA) + (-0.02438 + Refinement_offset*(-0.9945053189437703))*Sin(AoA), -(0.07182 + Refinement_offset*(-0.10468605729775932))*Sin(AoA) + (-0.02438 + Refinement_offset*(-0.9945053189437703))*Cos(AoA), 0};
Point(104) = {(0.10073 + Refinement_offset*(-0.05987252241637181))*Cos(AoA) + (-0.0266 + Refinement_offset*(-0.9982060313680242))*Sin(AoA), -(0.10073 + Refinement_offset*(-0.05987252241637181))*Sin(AoA) + (-0.0266 + Refinement_offset*(-0.9982060313680242))*Cos(AoA), 0};
Point(105) = {(0.13407 + Refinement_offset*(-0.03180729230082911))*Cos(AoA) + (-0.02809 + Refinement_offset*(-0.9994940200704002))*Sin(AoA), -(0.13407 + Refinement_offset*(-0.03180729230082911))*Sin(AoA) + (-0.02809 + Refinement_offset*(-0.9994940200704002))*Cos(AoA), 0};
Point(106) = {(0.1715 + Refinement_offset*(-0.011409662872809624))*Cos(AoA) + (-0.02888 + Refinement_offset*(-0.9999349076780593))*Sin(AoA), -(0.1715 + Refinement_offset*(-0.011409662872809624))*Sin(AoA) + (-0.02888 + Refinement_offset*(-0.9999349076780593))*Cos(AoA), 0};
Point(107) = {(0.21268 + Refinement_offset*(0.004534564689269407))*Cos(AoA) + (-0.029 + Refinement_offset*(-0.999989718808688))*Sin(AoA), -(0.21268 + Refinement_offset*(0.004534564689269407))*Sin(AoA) + (-0.029 + Refinement_offset*(-0.999989718808688))*Cos(AoA), 0};
Point(108) = {(0.25719 + Refinement_offset*(0.01636148007775364))*Cos(AoA) + (-0.02852 + Refinement_offset*(-0.9998661420258541))*Sin(AoA), -(0.25719 + Refinement_offset*(0.01636148007775364))*Sin(AoA) + (-0.02852 + Refinement_offset*(-0.9998661420258541))*Cos(AoA), 0};
Point(109) = {(0.30456 + Refinement_offset*(0.025370467165811244))*Cos(AoA) + (-0.02752 + Refinement_offset*(-0.9996781178938491))*Sin(AoA), -(0.30456 + Refinement_offset*(0.025370467165811244))*Sin(AoA) + (-0.02752 + Refinement_offset*(-0.9996781178938491))*Cos(AoA), 0};
Point(110) = {(0.35426 + Refinement_offset*(0.03217143892932102))*Cos(AoA) + (-0.02608 + Refinement_offset*(-0.9994823652857598))*Sin(AoA), -(0.35426 + Refinement_offset*(0.03217143892932102))*Sin(AoA) + (-0.02608 + Refinement_offset*(-0.9994823652857598))*Cos(AoA), 0};
Point(111) = {(0.40572 + Refinement_offset*(0.03759952259715311))*Cos(AoA) + (-0.02428 + Refinement_offset*(-0.9992928879465051))*Sin(AoA), -(0.40572 + Refinement_offset*(0.03759952259715311))*Sin(AoA) + (-0.02428 + Refinement_offset*(-0.9992928879465051))*Cos(AoA), 0};
Point(112) = {(0.45837 + Refinement_offset*(0.042375174107941796))*Cos(AoA) + (-0.02217 + Refinement_offset*(-0.9991017689001064))*Sin(AoA), -(0.45837 + Refinement_offset*(0.042375174107941796))*Sin(AoA) + (-0.02217 + Refinement_offset*(-0.9991017689001064))*Cos(AoA), 0};
Point(113) = {(0.51161 + Refinement_offset*(0.046419867889560595))*Cos(AoA) + (-0.0198 + Refinement_offset*(-0.9989220169087855))*Sin(AoA), -(0.51161 + Refinement_offset*(0.046419867889560595))*Sin(AoA) + (-0.0198 + Refinement_offset*(-0.9989220169087855))*Cos(AoA), 0};
Point(114) = {(0.56484 + Refinement_offset*(0.050033880242012836))*Cos(AoA) + (-0.01723 + Refinement_offset*(-0.9987475210622191))*Sin(AoA), -(0.56484 + Refinement_offset*(0.050033880242012836))*Sin(AoA) + (-0.01723 + Refinement_offset*(-0.9987475210622191))*Cos(AoA), 0};
Point(115) = {(0.61748 + Refinement_offset*(0.05351513878553522))*Cos(AoA) + (-0.0145 + Refinement_offset*(-0.9985670382707236))*Sin(AoA), -(0.61748 + Refinement_offset*(0.05351513878553522))*Sin(AoA) + (-0.0145 + Refinement_offset*(-0.9985670382707236))*Cos(AoA), 0};
Point(116) = {(0.66898 + Refinement_offset*(0.055924077689497705))*Cos(AoA) + (-0.01167 + Refinement_offset*(-0.9984350241926507))*Sin(AoA), -(0.66898 + Refinement_offset*(0.055924077689497705))*Sin(AoA) + (-0.01167 + Refinement_offset*(-0.9984350241926507))*Cos(AoA), 0};
Point(117) = {(0.71883 + Refinement_offset*(0.05565906052080251))*Cos(AoA) + (-0.00887 + Refinement_offset*(-0.998449832982079))*Sin(AoA), -(0.71883 + Refinement_offset*(0.05565906052080251))*Sin(AoA) + (-0.00887 + Refinement_offset*(-0.998449832982079))*Cos(AoA), 0};
Point(118) = {(0.76644 + Refinement_offset*(0.0525950289209168))*Cos(AoA) + (-0.00628 + Refinement_offset*(-0.9986159236327087))*Sin(AoA), -(0.76644 + Refinement_offset*(0.0525950289209168))*Sin(AoA) + (-0.00628 + Refinement_offset*(-0.9986159236327087))*Cos(AoA), 0};
Point(119) = {(0.81118 + Refinement_offset*(0.04747422480287902))*Cos(AoA) + (-0.00403 + Refinement_offset*(-0.9988724633202007))*Sin(AoA), -(0.81118 + Refinement_offset*(0.04747422480287902))*Sin(AoA) + (-0.00403 + Refinement_offset*(-0.9988724633202007))*Cos(AoA), 0};
Point(120) = {(0.85241 + Refinement_offset*(0.04096650493100905))*Cos(AoA) + (-0.0022 + Refinement_offset*(-0.9991605203738474))*Sin(AoA), -(0.85241 + Refinement_offset*(0.04096650493100905))*Sin(AoA) + (-0.0022 + Refinement_offset*(-0.9991605203738474))*Cos(AoA), 0};
Point(121) = {(0.88957 + Refinement_offset*(0.03265896194673964))*Cos(AoA) + (-0.00082 + Refinement_offset*(-0.9994665538198673))*Sin(AoA), -(0.88957 + Refinement_offset*(0.03265896194673964))*Sin(AoA) + (-0.00082 + Refinement_offset*(-0.9994665538198673))*Cos(AoA), 0};
Point(122) = {(0.9221 + Refinement_offset*(0.022068457361333668))*Cos(AoA) + (8.0e-5 + Refinement_offset*(-0.9997564619394521))*Sin(AoA), -(0.9221 + Refinement_offset*(0.022068457361333668))*Sin(AoA) + (8.0e-5 + Refinement_offset*(-0.9997564619394521))*Cos(AoA), 0};
Point(123) = {(0.94952 + Refinement_offset*(0.009197909352374939))*Cos(AoA) + (0.00052 + Refinement_offset*(-0.9999576983370574))*Sin(AoA), -(0.94952 + Refinement_offset*(0.009197909352374939))*Sin(AoA) + (0.00052 + Refinement_offset*(-0.9999576983370574))*Cos(AoA), 0};
Point(124) = {(0.97134 + Refinement_offset*(-0.00541922842691276))*Cos(AoA) + (0.00057 + Refinement_offset*(-0.9999853158738167))*Sin(AoA), -(0.97134 + Refinement_offset*(-0.00541922842691276))*Sin(AoA) + (0.00057 + Refinement_offset*(-0.9999853158738167))*Cos(AoA), 0};
Point(125) = {(0.98718 + Refinement_offset*(-0.020855348516384892))*Cos(AoA) + (0.00037 + Refinement_offset*(-0.9997825035667808))*Sin(AoA), -(0.98718 + Refinement_offset*(-0.020855348516384892))*Sin(AoA) + (0.00037 + Refinement_offset*(-0.9997825035667808))*Cos(AoA), 0};
Point(126) = {(1.0 + Refinement_offset*(0.09340082047006461))*Cos(AoA) + (0.0 + Refinement_offset*(0.9956285887495994))*Sin(AoA), -(1.0 + Refinement_offset*(0.09340082047006461))*Sin(AoA) + (0.0 + Refinement_offset*(0.9956285887495994))*Cos(AoA), 0};
Point(127) = {(1.0 + Refinement_offset*(-0.03734250138844637))*Cos(AoA) + (0.0 + Refinement_offset*(-0.9993025255597294))*Sin(AoA), -(1.0 + Refinement_offset*(-0.03734250138844637))*Sin(AoA) + (0.0 + Refinement_offset*(-0.9993025255597294))*Cos(AoA), 0};
Line(15) = {26, 92};
Line(16) = {32, 98};
Line(17) = {37, 103};
Line(18) = {1, 126};
Line(19) = {1, 127};
Spline(20) = {126, 68:92};
Spline(21) = {92:98};
Spline(22) = {98:103};
Spline(23) = {103:125, 127};
Line(24) = {92, 67};
Line(25) = {103, 66};
Point(128) = {x_TE + Strip_length*chord, y_TE + (0.15), 0};
Point(129) = {x_TE + Strip_length*chord, y_TE + (0.0), 0};
Point(130) = {x_TE + Strip_length*chord, y_TE + (-0.15), 0};
Line(26) = {126, 128};
Line(27) = {1, 129};
Line(28) = {127, 130};
Line(29) = {129, 128};
Line(30) = {129, 130};
loop1 = newcl; Curve Loop(loop1) = {6, 12, -25, 23, 28, -30, 29, -26, 20, 24, -13, 8, 9, 10, 11};
Plane Surface(1) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {1, 15, -20, -18};
Plane Surface(2) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {le_top, 16, -21, -15};
Plane Surface(3) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {le_bottom, 17, -22, -16};
Plane Surface(4) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {3, 19, -23, -17};
Plane Surface(5) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {27, 29, -26, -18};
Plane Surface(6) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {27, 30, -28, -19};
Plane Surface(7) = {loop1};
loop1 = newcl; Curve Loop(loop1) = {14, -24, 21, 22, 25};
Plane Surface(8) = {loop1};
Transfinite Curve {15, 16, 17, 18, 19} = (2*Floor((N_refinement)/2) + 1) Using Progression P_refinement;
Transfinite Curve {20} = (2*Floor((N_airfoil_top)/2) + 1) Using Progression 1;
Transfinite Curve {23} = (2*Floor((N_airfoil_bottom)/2) + 1) Using Progression 1;
Transfinite Curve {le_top, 21} = 27 Using Progression 0.8503401360544218;
Transfinite Curve {le_bottom, 22} = 25 Using Progression 1.1892989698591128;
Transfinite Curve {26, 27, 28} = 35 Using Progression 1.0;
Transfinite Curve {29} = (2*Floor((N_refinement)/2) + 1) Using Progression 1;
Transfinite Curve {30} = (2*Floor((N_refinement)/2) + 1) Using Progression 1;
Transfinite Surface {2};
Transfinite Surface {3};
Transfinite Surface {4};
Transfinite Surface {5};
Transfinite Surface {6};
Transfinite Surface {7};
// Upstream strip fused with the band: a block from the strip end to the band around the leading-edge spline,
// 50 elements across (the leading-edge ones) and 18 along, from 0.00477 at the band to Size_upstream
Transfinite Curve {24, 25} = 19 Using Progression 1.1771528804940368;
Transfinite Surface {8} = {66, 67, 92, 103};

// ---- Structured upstream strip
// 32 elements along, 50 across
loop1 = newcl; Curve Loop(loop1) = {7, 13, -14, -12};
Plane Surface(9) = {loop1};
Transfinite Curve {12, 13} = 33 Using Progression 1;
Transfinite Curve {7, 14} = 51 Using Progression 1;
Transfinite Surface {9};

// ---- Node distributions
// Quads: the recombination is all-quad only with an even number of boundary edges, so every
// transfinite curve gets an odd number of nodes (Gmsh already does it for the free curves)
Transfinite Curve {1} = (2*Floor((N_airfoil_top)/2) + 1) Using Progression 1;
Transfinite Curve {3} = (2*Floor((N_airfoil_bottom)/2) + 1) Using Progression 1;
Transfinite Curve {6} = 7 Using Progression 0.6627341534367575;
Transfinite Curve {8} = 7 Using Progression 1.5098267733008095;

// ---- Size fields
// Wake box: from the trailing edge Wake_length chords downstream, ±Wake_width across
Field[1] = Box;
Field[1].VIn = Size_wake*chord;
Field[1].VOut = Size_farfield*chord;
Field[1].XMin = x_TE;
Field[1].XMax = x_TE + Wake_length*chord;
Field[1].YMin = y_TE - Wake_width*chord;
Field[1].YMax = y_TE + Wake_width*chord;
Field[1].Thickness = Wake_width*chord;
// Upstream box, for eddies entering at the inlet: from Upstream_length chords ahead of the leading edge
// (the most upstream airfoil point) to it, ±Upstream_width across
Field[2] = Box;
Field[2].VIn = Size_upstream*chord;
Field[2].VOut = Size_farfield*chord;
Field[2].XMin = x_LE - Upstream_length*chord;
Field[2].XMax = x_LE;
Field[2].YMin = y_LE - Upstream_width*chord;
Field[2].YMax = y_LE + Upstream_width*chord;
Field[2].Thickness = Upstream_width*chord;
// Away from the edges of the structured blocks the unstructured mesh grows from their spacing by 0.2 per unit
// length (about 1.2 per element) up to Size_farfield
Field[3] = Extend;
Field[3].CurvesList = {23, 28, 30, 29, 26, 20, 24, 25, 12, 13};
Field[3].SizeMax = Size_farfield*chord;
Field[3].DistMax = Size_farfield*chord/0.2;
Field[3].Power = 1;
// The background size is the smallest of these
Field[4] = Min;
Field[4].FieldsList = {1, 2, 3};
Background Field = 4;

// ---- Recombination into quadrilaterals
// Full-quad on the unstructured surface (the structured blocks keep their nodes), so no triangle is left next to the band
Mesh.RecombinationAlgorithm = 3;
Recombine Surface {1, 2, 3, 4, 5, 6, 7, 8, 9};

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
