// Joystick XY à spirale (flexure plane) — mini : Ø16 mm, course ±2 mm
// Ouvrir dans OpenSCAD (gratuit, openscad.org) : F5 = aperçu, F6 = rendu, puis Fichier > Exporter > STL

// --- PARAMÈTRES ---
d_ext        = 16;    // Diamètre extérieur de l'anneau (mm) — max 16
largeur_bord = 1.2;   // Largeur de l'anneau extérieur (mm)
d_moyeu      = 4;     // Diamètre du moyeu central (mm)
trou_manche  = 2;     // Trou central pour l'axe (0 = pas de trou)
hauteur      = 3;     // Épaisseur de la pièce (mm)
nb_bras      = 2;     // Nombre de bras
ep_lame      = 0.6;   // Épaisseur des lames (≈ 1,5 × buse 0.4)
tours        = 0.8;   // Enroulement de chaque bras
course       = 2;     // Déplacement visé ± (mm), pour vérif ci-dessous
pas          = 120;   // Finesse de la spirale
$fn = 64;

r_ext = d_ext/2;
r_in  = r_ext - largeur_bord;  // bord intérieur de l'anneau
r_hub = d_moyeu/2;

// Jeu radial libre entre deux bras voisins
jeu = (r_in - r_hub) / tours / nb_bras - ep_lame;
echo(str("Jeu entre bras = ", jeu, " mm  (course demandée ±", course, " mm)"));

// Lame en spirale d'Archimède, sous forme d'un seul polygone (rapide)
module bras() {
    a_max = tours*360;
    r0 = r_hub - 0.3;  r1 = r_in + 0.3;   // ancrage dans moyeu / anneau
    pts_ext = [for (i=[0:pas]) let(t=i/pas, a=t*a_max, r=r0+t*(r1-r0)+ep_lame/2) [r*cos(a), r*sin(a)]];
    pts_int = [for (i=[pas:-1:0]) let(t=i/pas, a=t*a_max, r=r0+t*(r1-r0)-ep_lame/2) [r*cos(a), r*sin(a)]];
    polygon(concat(pts_ext, pts_int));
}

module joystick() {
    difference() {
        linear_extrude(hauteur) union() {
            difference() { circle(r=r_ext); circle(r=r_in); }
            circle(r=r_hub);
            for (b=[0:nb_bras-1]) rotate(b*360/nb_bras) bras();
        }
        if (trou_manche > 0) translate([0,0,-1]) cylinder(h=hauteur+2, d=trou_manche);
    }
}

joystick();
