// CONCEPT — fixation renforcée pour un fil en L (Ø0,4 mm)
// Pièce de démonstration, pas adaptée à un boîtier précis.
// Le petit côté du L est couché dans une rainure sur toute sa longueur,
// son bout est plié à 90° vers le bas dans un trou : il ne peut plus glisser.

d_fil      = 0.4;   // Diamètre du fil
jeu_fil    = 0.1;   // Jeu de rainure (rainure = 0,5 mm)
l_petit    = 5.8;   // Petit côté du L (dans la fixation)
l_grand    = 7.5;   // Grand côté du L (libre, vers le centre)
l_pli      = 2.0;   // Bout plié vers le bas (traverse le fond, à replier dessous)
ep_fond    = 1.0;   // Épaisseur du fond sous la fixation
larg_bloc  = 2.0;   // Largeur du bloc de fixation
h_bloc     = 1.6;   // Hauteur du bloc au-dessus du fond
d_trou     = 0.6;   // Trou de blocage (fil 0,4 + jeu)
$fn = 32;

rainure = d_fil + jeu_fil;
z_fil = ep_fond + 0.4;           // hauteur de l'axe du fil

module fixation() {
    difference() {
        union() {
            translate([-larg_bloc/2, -0.2, 0]) cube([larg_bloc, l_petit + 0.8, ep_fond]);    // morceau de fond
            translate([-larg_bloc/2, 0.3, 0]) cube([larg_bloc, l_petit + 0.3, ep_fond + h_bloc]); // bloc
        }
        // rainure ouverte par le dessus, sur toute la longueur du petit côté
        translate([-rainure/2, -1, z_fil - rainure/2]) cube([rainure, l_petit + 1 + rainure/2, 10]);
        // trou de blocage vertical au bout, traversant (le fil peut ressortir dessous et être replié)
        translate([0, l_petit, -1]) cylinder(h = 10, d = d_trou);   // traversant
    }
}

module fil() {
    color("orange") {
        rotate([-90,0,0]) translate([0,-z_fil,0]) cylinder(h = l_petit, d = d_fil);              // petit côté
        translate([0,0,z_fil]) rotate([0,-90,0]) cylinder(h = l_grand, d = d_fil);               // grand côté (sort du bloc)
        translate([0, l_petit, z_fil - l_pli]) cylinder(h = l_pli, d = d_fil);                   // bout plié
    }
}

fixation();
fil();
