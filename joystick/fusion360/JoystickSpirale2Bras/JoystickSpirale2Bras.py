# Joystick XY à spirale, version 2 bras — script Fusion 360 (Python)
# Fusion : Utilitaires > Compléments (Shift+S) > onglet Scripts > "+" > choisir ce dossier > Exécuter
#
# - Hauteurs (spirale, plot, aimant) : modifiables ensuite dans Modifier > Modifier les paramètres
# - Forme de la spirale (diamètres, nb de bras, tours, épaisseur) : changer les valeurs
#   ci-dessous puis relancer le script (les splines ne suivent pas les paramètres).

import adsk.core, adsk.fusion, traceback, math

# --- PARAMÈTRES (mm) ---
D_EXT        = 16.5   # Diamètre extérieur
LARGEUR_BORD = 1.0    # Largeur de l'anneau extérieur
D_MOYEU      = 4.0    # Diamètre du plot central
NB_BRAS      = 2
EP_LAME      = 0.8    # Épaisseur des lames (2 passages de buse 0.4)
TOURS        = 0.8    # Enroulement de chaque bras
ANCRAGE      = 0.3    # Pénétration des bras dans moyeu/anneau
PAS          = 40     # Points par spline

HAUTEUR      = 2.0    # Épaisseur de la spirale
DEPASSE      = 1.0    # Le plot dépasse de X mm au-dessus
D_AIMANT     = 2.0
H_AIMANT     = 2.0
JEU_AIMANT   = 0.15

CM = 0.1  # l'API Fusion travaille en cm


def run(context):
    ui = None
    try:
        app = adsk.core.Application.get()
        ui = app.userInterface
        design = adsk.fusion.Design.cast(app.activeProduct)
        if not design:
            ui.messageBox("Ouvrez un design Fusion avant de lancer le script.")
            return
        design.designType = adsk.fusion.DesignTypes.ParametricDesignType
        root = design.rootComponent
        xy = root.xYConstructionPlane
        V = adsk.core.ValueInput

        # Paramètres utilisateur (modifiables après coup)
        def param(nom, val, commentaire):
            p = design.userParameters.itemByName(nom)
            if p:
                p.expression = "%g mm" % val
            else:
                design.userParameters.add(nom, V.createByString("%g mm" % val), "mm", commentaire)
        param("hauteur", HAUTEUR, "Épaisseur de la spirale")
        param("depasse", DEPASSE, "Dépassement du plot au-dessus")
        param("d_aimant", D_AIMANT, "Diamètre aimant")
        param("h_aimant", H_AIMANT, "Hauteur aimant")
        param("jeu_aimant", JEU_AIMANT, "Jeu logement aimant")

        extrudes = root.features.extrudeFeatures
        NEW = adsk.fusion.FeatureOperations.NewBodyFeatureOperation

        def extruder(profil, expr, op=NEW, corps=None):
            ei = extrudes.createInput(profil, op)
            ei.setDistanceExtent(False, V.createByString(expr))
            if corps:
                ei.participantBodies = corps
            return extrudes.add(ei)

        r_ext = D_EXT / 2
        r_in = r_ext - LARGEUR_BORD
        r_hub = D_MOYEU / 2

        # 1. Anneau extérieur
        sk = root.sketches.add(xy); sk.name = "Anneau"
        c = sk.sketchCurves.sketchCircles
        c.addByCenterRadius(adsk.core.Point3D.create(0, 0, 0), r_ext * CM)
        c.addByCenterRadius(adsk.core.Point3D.create(0, 0, 0), r_in * CM)
        prof = [p for p in sk.profiles if p.profileLoops.count == 2][0]
        anneau = extruder(prof, "hauteur").bodies.item(0)
        anneau.name = "Joystick spirale"

        # 2. Plot central plein (hauteur + dépassement)
        sk = root.sketches.add(xy); sk.name = "Plot"
        sk.sketchCurves.sketchCircles.addByCenterRadius(adsk.core.Point3D.create(0, 0, 0), r_hub * CM)
        outils = adsk.core.ObjectCollection.create()
        outils.add(extruder(sk.profiles.item(0), "hauteur + depasse").bodies.item(0))

        # 3. Bras en spirale d'Archimède
        r0 = r_hub - ANCRAGE
        r1 = r_in + ANCRAGE
        a_max = TOURS * 2 * math.pi
        for b in range(NB_BRAS):
            rot = b * 2 * math.pi / NB_BRAS
            sk = root.sketches.add(xy); sk.name = "Bras %d" % (b + 1)
            bords = []
            for decal in (EP_LAME / 2, -EP_LAME / 2):
                pts = adsk.core.ObjectCollection.create()
                for i in range(PAS + 1):
                    t = i / PAS
                    a = rot + t * a_max
                    r = r0 + t * (r1 - r0) + decal
                    pts.add(adsk.core.Point3D.create(r * math.cos(a) * CM, r * math.sin(a) * CM, 0))
                bords.append(sk.sketchCurves.sketchFittedSplines.add(pts))
            L = sk.sketchCurves.sketchLines
            L.addByTwoPoints(bords[0].startSketchPoint, bords[1].startSketchPoint)
            L.addByTwoPoints(bords[0].endSketchPoint, bords[1].endSketchPoint)
            outils.add(extruder(sk.profiles.item(0), "hauteur").bodies.item(0))

        # 4. Fusion de tous les corps
        comb = root.features.combineFeatures
        ci = comb.createInput(anneau, outils)
        ci.operation = adsk.fusion.FeatureOperations.JoinFeatureOperation
        comb.add(ci)

        # 5. Logement de l'aimant, ouvert par-dessous
        sk = root.sketches.add(xy); sk.name = "Aimant"
        cercle = sk.sketchCurves.sketchCircles.addByCenterRadius(
            adsk.core.Point3D.create(0, 0, 0), (D_AIMANT + JEU_AIMANT) / 2 * CM)
        sk.sketchDimensions.addDiameterDimension(
            cercle, adsk.core.Point3D.create(0.3, 0.3, 0)).parameter.expression = "d_aimant + jeu_aimant"
        extruder(sk.profiles.item(0), "h_aimant + jeu_aimant",
                 adsk.fusion.FeatureOperations.CutFeatureOperation, [anneau])

        app.activeViewport.fit()
        ui.messageBox("Joystick généré.\nHauteurs : Modifier > Modifier les paramètres.\n"
                      "Congés : ajoutez-les avec l'outil Congé (r = 0,4 mm) aux jonctions.")
    except:
        if ui:
            ui.messageBox("Erreur :\n" + traceback.format_exc())
