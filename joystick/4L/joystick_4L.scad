// Joystick 4 L — Ø16,5 mm, 4 fils en L disposés en moulinet autour de l'axe
// Chaque fil : petit côté couché dans une rainure + bout plié dans un trou traversant,
// grand côté libre qui vient toucher l'axe. Les 4 grands côtés forment un carré autour de l'axe.

d_ext     = 16.5;  // Diamètre extérieur
ep_paroi  = 0.8;   // Paroi extérieure
ep_fond   = 0.8;   // Épaisseur du fond
h_tot     = 2.0;   // Hauteur du boîtier (sans l'axe)
d_axe     = 4.0;   // Diamètre de l'axe/plot central (contient l'aimant Ø2)
d_fil     = 0.4;   // Diamètre du fil
jeu_fil   = 0.1;
c_coin    = 6.0;   // Distance du coin du L à l'axe de symétrie (position de la fixation)
l_petit   = 3.0;   // Petit côté (dans la rainure, jusqu'au trou)
d_trou    = 0.6;   // Trou de blocage traversant
marge_bloc= 0.9;   // Matière autour de la rainure
course    = 2.0;   // Course visée ±
eps_max   = 1.2;   // Allongement max admissible du fil en % (corde à piano ≈1,2 ; Nitinol ≈5)
ep_couv   = 0.8;   // Épaisseur du couvercle-cale
depasse   = 1.0;   // L'axe dépasse de X mm au-dessus du couvercle
$fn = 48;

r_ext = d_ext/2;
a = d_axe/2 + d_fil/2;              // les grands côtés frôlent l'axe
bout = -min(a*0.8, 1.0);            // le grand côté s'arrête juste après l'axe (pas de croisement)
l_grand = c_coin - bout;
z_fil = ep_fond + d_fil/2 + 0.05;
L_libre = c_coin;                   // bras de levier : du coin au point de contact (x=0)
d_max = 2*(eps_max/100)*L_libre*L_libre/(3*d_fil);

echo(str("Grand côté = ", l_grand, " mm ; petit côté = ", l_petit, " mm (+ pli dans le trou)"));
echo(str("Course max sans casser le fil (", eps_max, " %) ≈ ±", d_max, " mm  — visée ±", course, " mm"));
assert(norm([c_coin, a]) < r_ext - ep_paroi, "Coin du L hors du boîtier");
assert(norm([c_coin, a - l_petit]) < r_ext - ep_paroi - d_trou/2, "Trou hors du boîtier");

// trajet 2D d'un fil (fil n°0) : petit côté vertical, grand côté horizontal
module trajet(r) {
    hull() { translate([c_coin, a]) circle(r); translate([c_coin, a - l_petit]) circle(r); }
    hull() { translate([c_coin, a]) circle(r); translate([bout, a]) circle(r); }
}
module petit_cote(r) {
    hull() { translate([c_coin, a]) circle(r); translate([c_coin, a - l_petit]) circle(r); }
}

module boitier() {
    difference() {
        union() {
            cylinder(h = ep_fond, r = r_ext);
            difference() { cylinder(h = h_tot, r = r_ext); translate([0,0,-1]) cylinder(h = h_tot+2, r = r_ext - ep_paroi); }
            for (k = [0:3]) rotate(k*90)
                linear_extrude(h_tot) intersection() {
                    petit_cote(d_fil/2 + jeu_fil/2 + marge_bloc);
                    circle(r = r_ext - 0.01);
                }
        }
        for (k = [0:3]) rotate(k*90) {
            // rainure ouverte par le dessus, petit côté + départ du grand côté
            translate([0,0,z_fil - (d_fil+jeu_fil)/2]) linear_extrude(10)
                intersection() { trajet((d_fil+jeu_fil)/2); petit_cote(5); }
            // trou de blocage traversant
            translate([c_coin, a - l_petit, -1]) cylinder(h = 10, d = d_trou);
        }
        // dégagement sous le fond pour replier les bouts de fil
        for (k = [0:3]) rotate(k*90) translate([c_coin, a - l_petit, -0.01])
            linear_extrude(d_fil + 0.05) hull() { circle(d = d_trou); translate([-1.5, 0]) circle(d = d_trou); }
    }
}

module fils() {
    color("orange") for (k = [0:3]) rotate(k*90) {
        translate([0,0,z_fil - d_fil/2]) linear_extrude(d_fil) trajet(d_fil/2);
        translate([c_coin, a - l_petit, 0]) cylinder(h = z_fil, d = d_fil);                 // pli vers le bas
        translate([c_coin, a - l_petit, d_fil/2]) rotate([0,-90,0]) cylinder(h = 1.5, d = d_fil); // replié dessous
    }
}

// Couvercle-cale : posé sur la paroi, il plaque les fils dans leurs rainures.
// Son trou central = axe + 2 × course : l'axe tape le bord à ±course, dans toutes les directions.
module couvercle() {
    difference() {
        cylinder(h = ep_couv, r = r_ext);
        translate([0,0,-1]) cylinder(h = ep_couv + 2, d = d_axe + 2*course);
    }
}
echo(str("Trou de la cale = Ø", d_axe + 2*course, " mm  ->  course ±", course, " mm"));
assert(c_coin - marge_bloc - d_fil > d_axe/2 + course, "L'axe toucherait une fixation avant la cale");

module axe(dx = 0) { color("silver") translate([dx,0,ep_fond + 0.1]) cylinder(h = h_tot + ep_couv + depasse - ep_fond - 0.1, d = d_axe); }

piece = "tout"; // "boitier", "couvercle" (export STL) ou "tout"
if (piece == "boitier") boitier();
else if (piece == "couvercle") couvercle();
else { boitier(); fils(); axe(); color("orange", 0.5) translate([0,0,h_tot]) couvercle(); }
