# Boîtier du joystick 4 L (réceptacles des fils) — script Fusion 360 (Python)
# Fusion : Utilitaires > Compléments (Shift+S) > onglet Scripts > "+" > choisir ce dossier > Exécuter
# Pour changer les dimensions : modifier les valeurs ci-dessous et relancer dans un nouveau design.

import adsk.core, adsk.fusion, traceback, math

# --- PARAMÈTRES (mm) ---
D_EXT      = 16.5   # Diamètre extérieur
EP_PAROI   = 0.8    # Paroi extérieure
EP_FOND    = 0.8    # Fond
H_TOT      = 2.0    # Hauteur du boîtier
D_AXE      = 4.0    # Diamètre de l'axe central (sert à placer les fils)
D_FIL      = 0.4    # Diamètre du fil
JEU_FIL    = 0.1    # Rainure = fil + jeu
C_COIN     = 6.0    # Position du coin du L
L_PETIT    = 3.0    # Petit côté (dans la rainure, jusqu'au trou)
D_TROU     = 0.6    # Trou de blocage traversant
MARGE_BLOC = 0.9    # Matière autour de la rainure
L_REPLI    = 1.5    # Longueur du creux sous le fond pour replier le bout du fil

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
        F = adsk.fusion.FeatureOperations
        P = adsk.core.Point3D

        r_ext = D_EXT / 2
        a = D_AXE / 2 + D_FIL / 2          # les grands côtés frôlent l'axe
        r_g = (D_FIL + JEU_FIL) / 2        # demi-largeur de rainure
        r_b = r_g + MARGE_BLOC             # demi-largeur des blocs
        z_rainure = EP_FOND                # fond de rainure

        def rot(x, y, k):
            t = k * math.pi / 2
            return (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t))

        def pt(x, y):
            return P.create(x * CM, y * CM, 0)

        def plan(z):
            if z == 0:
                return xy
            pi = root.constructionPlanes.createInput()
            pi.setByOffset(xy, V.createByReal(z * CM))
            return root.constructionPlanes.add(pi)

        def oblong(sk, p1, p2, r):
            # deux cercles + un rectangle = forme oblongue (tous les profils seront pris)
            c = sk.sketchCurves.sketchCircles
            c.addByCenterRadius(pt(*p1), r * CM)
            c.addByCenterRadius(pt(*p2), r * CM)
            dx, dy = p2[0] - p1[0], p2[1] - p1[1]
            n = math.hypot(dx, dy)
            nx, ny = -dy / n * r, dx / n * r
            q = [(p1[0] + nx, p1[1] + ny), (p2[0] + nx, p2[1] + ny), (p2[0] - nx, p2[1] - ny), (p1[0] - nx, p1[1] - ny)]
            L = sk.sketchCurves.sketchLines
            for i in range(4):
                L.addByTwoPoints(pt(*q[i]), pt(*q[(i + 1) % 4]))

        def rectangle(sk, p1, p2, r):
            dx, dy = p2[0] - p1[0], p2[1] - p1[1]
            n = math.hypot(dx, dy)
            nx, ny = -dy / n * r, dx / n * r
            q = [(p1[0] + nx, p1[1] + ny), (p2[0] + nx, p2[1] + ny), (p2[0] - nx, p2[1] - ny), (p1[0] - nx, p1[1] - ny)]
            L = sk.sketchCurves.sketchLines
            for i in range(4):
                L.addByTwoPoints(pt(*q[i]), pt(*q[(i + 1) % 4]))

        def tous_profils(sk):
            col = adsk.core.ObjectCollection.create()
            for p in sk.profiles:
                col.add(p)
            return col

        def extruder(profils, hauteur, op, corps=None):
            ei = root.features.extrudeFeatures.createInput(profils, op)
            ei.setDistanceExtent(False, V.createByReal(hauteur * CM))
            if corps:
                ei.participantBodies = [corps]
            return root.features.extrudeFeatures.add(ei)

        # 1. Fond
        sk = root.sketches.add(xy); sk.name = "Fond"
        sk.sketchCurves.sketchCircles.addByCenterRadius(pt(0, 0), r_ext * CM)
        corps = extruder(sk.profiles.item(0), EP_FOND, F.NewBodyFeatureOperation).bodies.item(0)
        corps.name = "Boitier 4L"

        # 2. Paroi
        sk = root.sketches.add(plan(EP_FOND)); sk.name = "Paroi"
        sk.sketchCurves.sketchCircles.addByCenterRadius(pt(0, 0), r_ext * CM)
        sk.sketchCurves.sketchCircles.addByCenterRadius(pt(0, 0), (r_ext - EP_PAROI) * CM)
        anneau = [p for p in sk.profiles if p.profileLoops.count == 2][0]
        extruder(anneau, H_TOT - EP_FOND, F.JoinFeatureOperation, corps)

        # 2b. 4 blocs de fixation (rejoignent la paroi)
        sk = root.sketches.add(plan(EP_FOND)); sk.name = "Blocs"
        for k in range(4):
            oblong(sk, rot(C_COIN, a, k), rot(C_COIN, a - L_PETIT, k), r_b)
        extruder(tous_profils(sk), H_TOT - EP_FOND, F.JoinFeatureOperation, corps)

        # 3. Rainures (ouvertes par le dessus) : petit côté + départ du grand côté dans le bloc
        sk = root.sketches.add(plan(z_rainure)); sk.name = "Rainures"
        for k in range(4):
            coin = rot(C_COIN, a, k)
            oblong(sk, coin, rot(C_COIN, a - L_PETIT, k), r_g)
            rectangle(sk, rot(C_COIN - r_b - 0.2, a, k), coin, r_g)
        extruder(tous_profils(sk), H_TOT - z_rainure + 0.1, F.CutFeatureOperation, corps)

        # 4. Trous de blocage traversants
        sk = root.sketches.add(xy); sk.name = "Trous"
        for k in range(4):
            sk.sketchCurves.sketchCircles.addByCenterRadius(pt(*rot(C_COIN, a - L_PETIT, k)), D_TROU / 2 * CM)
        extruder(tous_profils(sk), H_TOT + 0.1, F.CutFeatureOperation, corps)

        # 5. Creux sous le fond pour replier le bout des fils
        sk = root.sketches.add(xy); sk.name = "Creux repli"
        for k in range(4):
            oblong(sk, rot(C_COIN, a - L_PETIT, k), rot(C_COIN - L_REPLI, a - L_PETIT, k), D_TROU / 2)
        extruder(tous_profils(sk), D_FIL + 0.05, F.CutFeatureOperation, corps)

        app.activeViewport.fit()
        ui.messageBox("Boîtier 4 L généré.")
    except:
        if ui:
            ui.messageBox("Erreur :\n" + traceback.format_exc())
