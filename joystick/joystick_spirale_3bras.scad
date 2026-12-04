// Joystick XY à spirale (flexure plane) — mini : Ø16 mm, course ±2 mm
// Ouvrir dans OpenSCAD (gratuit, openscad.org) : F5 = aperçu, F6 = rendu, puis Fichier > Exporter > STL

// --- PARAMÈTRES ---
d_ext        = 16.5;  // Diamètre extérieur (mm) — max 16,5
largeur_bord = 1.0;   // Largeur de l'anneau extérieur (mm)
d_moyeu      = 4;     // Diamètre du moyeu central (mm)
d_aimant     = 2;     // Aimant cylindrique : diamètre (mm)
h_aimant     = 2;     // Aimant cylindrique : hauteur (mm)
jeu_aimant   = 0.15;  // Jeu de logement (serré/collé) — à ajuster selon imprimante
depasse      = 1;     // Le plot central dépasse de 1 mm au-dessus de la pièce
hauteur      = 2;     // Épaisseur de la spirale (mm)

d_guide      = 4;     // Diamètre du plot central plein (mm)
nb_bras      = 3;     // Nombre de bras
ep_lame      = 0.6;   // Épaisseur des lames (0.6 : bras courts, souplesse)
arrondi      = 0.4;   // Rayon des congés aux jonctions bras/moyeu/anneau
tours        = 0.6;   // Enroulement de chaque bras
course       = 2;     // Déplacement visé ± (mm), pour vérif ci-dessous
// --- BUTÉE (capot séparé, posé sur l'anneau) ---
avec_butee   = false; // true = capot de butée séparé (ajoute 1,7 mm de hauteur)
piece        = "spirale"; // "spirale", "butee" ou "tout" (assemblage pour aperçu)
ep_capot     = 1.2;   // Épaisseur du plateau de butée
jeu_capot    = 0.5;   // Espace entre spirale et capot (les bras ne frottent pas)
pas          = 120;   // Finesse de la spirale
h_guide = hauteur + (avec_butee ? jeu_capot + ep_capot : 0) + depasse;  // hauteur totale du plot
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
            // Plot central plein : sa face du dessus, lisse, sert d'appui
            // à la pièce du dessus qui glisse dessus (le plot peut tourner sans l'entraîner)
            cylinder(h=h_guide, d=d_guide);
        }
        // Logement de l'aimant, ouvert par-dessous (côté capteur)
        translate([0,0,-1]) cylinder(h=h_aimant+jeu_aimant+1, d=d_aimant+jeu_aimant);
    }
}

// Capot de butée : son trou laisse passer le canon de guidage avec ±course de jeu,
// donc le canon tape le bord du trou avant que les bras se touchent.
module butee() {
    difference() {
        cylinder(h=jeu_capot+ep_capot, r=r_ext);
        translate([0,0,-1]) cylinder(h=jeu_capot+1, r=r_in);          // dégagement au-dessus des bras
        translate([0,0,-1]) cylinder(h=jeu_capot+ep_capot+2, d=d_guide+2*course);
    }
}
assert(course < jeu, "Course > jeu entre bras : les bras se toucheraient avant la butée");

if (piece=="spirale") joystick();
else if (piece=="butee") translate([0,0,jeu_capot+ep_capot]) rotate([180,0,0]) butee(); // à plat pour l'impression
else { joystick(); color("orange", 0.6) translate([0,0,hauteur]) butee(); }
