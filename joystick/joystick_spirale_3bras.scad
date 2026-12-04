// Joystick XY à spirale (flexure plane) — mini : Ø16 mm, course ±2 mm
// Ouvrir dans OpenSCAD (gratuit, openscad.org) : F5 = aperçu, F6 = rendu, puis Fichier > Exporter > STL

// --- PARAMÈTRES ---
d_ext        = 16;    // Diamètre extérieur de l'anneau (mm) — max 16
largeur_bord = 1.2;   // Largeur de l'anneau extérieur (mm)
d_moyeu      = 4;     // Diamètre du moyeu central (mm)
d_axe        = 2;     // Diamètre de l'axe qui passe au centre (mm)
jeu_axe      = 0.25;  // Jeu axe/moyeu : l'axe tourne librement dans le moyeu
hauteur      = 3;     // Épaisseur de la spirale (mm)
h_guide      = 6;     // Hauteur du canon de guidage de l'axe (>= hauteur)
d_guide      = 4;     // Diamètre extérieur du canon de guidage
nb_bras      = 3;     // Nombre de bras
ep_lame      = 0.6;   // Épaisseur des lames (0.6 : bras courts, souplesse)
arrondi      = 0.4;   // Rayon des congés aux jonctions bras/moyeu/anneau
tours        = 0.55;  // Enroulement de chaque bras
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
        union() {
            // offset(-r) après offset(+r) = remplit les angles rentrants -> congés
            linear_extrude(hauteur) offset(r=-arrondi) offset(r=arrondi) union() {
                difference() { circle(r=r_ext); circle(r=r_in); }
                circle(r=r_hub);
                for (b=[0:nb_bras-1]) rotate(b*360/nb_bras) bras();
            }
            // Canon de guidage : maintient l'axe droit
            cylinder(h=h_guide, d=d_guide);
        }
        // Alésage lisse : l'axe tourne librement, donc il ne suit pas la rotation du moyeu
        translate([0,0,-1]) cylinder(h=h_guide+2, d=d_axe+jeu_axe);
    }
}

joystick();
