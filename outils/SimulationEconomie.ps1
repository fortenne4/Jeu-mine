# Simulation de progression de l'economie (mine privee) : ancienne version vs refonte.
# Modele simplifie, a recaler avec des mesures en jeu :
#   - un coup de pioche creuse ZONE_COUP (4,5 x 5,5 x 3 studs) ~ 0,34 "paquet" de 3x3x3 blocs de 2 studs ;
#   - chaque paquet contient au plus un minerai, avec la somme des chances de la couche (CouchesMine) ;
#   - casser un minerai = ceil(PV / puissance) coups ; surcout (deplacements, vente) x SURCOUT ;
#   - eclat parfait : +1 minerai si le minerai demande au moins 3 coups (on compte +50 % de chance de le reussir).
# Lancer : powershell -ExecutionPolicy Bypass -File outils/SimulationEconomie.ps1

$PAQUETS_PAR_COUP = (4.5 * 5.5 * 3) / 216
$SURCOUT = 1.35

# Couches de la mine privee : chances d'apparition (travail de Noah : NE PAS modifier ici sans lui)
$couches = @(
  @{ n = 1; m = @{ Quartz = 0.04; Soufre = 0.09; Charbon = 0.2 } },
  @{ n = 2; m = @{ Argent = 0.04; Quartz = 0.07; Soufre = 0.08; Charbon = 0.12 } },
  @{ n = 3; m = @{ Obsidienne = 0.03; Argent = 0.08; Quartz = 0.08 } },
  @{ n = 4; m = @{ Givrite = 0.06; Obsidienne = 0.07; Argent = 0.05 } },
  @{ n = 5; m = @{ Rubis = 0.035; Emeraude = 0.035; Givrite = 0.08 } },
  @{ n = 6; m = @{ Lunarite = 0.02; Rubis = 0.05; Emeraude = 0.05 } },
  @{ n = 7; m = @{ Diamant = 0.008; Lunarite = 0.02; Magmaite = 0.04 } },
  @{ n = 8; m = @{ Neantite = 0.008; Orichalque = 0.012; Diamant = 0.015 } }
)

$versions = @{
  Ancienne = @{
    prix = @{ Charbon = 1; Soufre = 2; Quartz = 4; Argent = 12; Obsidienne = 18; Givrite = 22; Emeraude = 40; Rubis = 45; Lunarite = 75; Magmaite = 90; Diamant = 150; Orichalque = 200; Neantite = 250 }
    pv   = @{ Charbon = 2; Soufre = 2; Quartz = 3; Argent = 4; Obsidienne = 6; Givrite = 6; Emeraude = 8; Rubis = 8; Lunarite = 11; Magmaite = 11; Diamant = 15; Orichalque = 15; Neantite = 18 }
    # pioche : prix, puissance, recharge, palier (couche max), minerais demandes
    pioches = @(
      @{ id = 'Bois'; prix = 0; p = 1; r = 0.6; c = 1; mat = @{} },
      @{ id = 'Pierre'; prix = 35; p = 1.4; r = 0.58; c = 2; mat = @{} },
      @{ id = 'Cuivre'; prix = 60; p = 1.6; r = 0.57; c = 3; mat = @{} },
      @{ id = 'Fer'; prix = 90; p = 1.8; r = 0.56; c = 4; mat = @{} },
      @{ id = 'Quartz'; prix = 120; p = 1.9; r = 0.56; c = 4; mat = @{} },
      @{ id = 'Givre'; prix = 150; p = 2; r = 0.55; c = 5; mat = @{} },
      @{ id = 'Volcan'; prix = 450; p = 3; r = 0.5; c = 6; mat = @{} },
      @{ id = 'Celeste'; prix = 1200; p = 4; r = 0.45; c = 7; mat = @{} },
      @{ id = 'Demon'; prix = 3000; p = 6; r = 0.42; c = 8; mat = @{} },
      @{ id = 'Neant'; prix = 7500; p = 8; r = 0.38; c = 8; mat = @{} },
      @{ id = 'Legende'; prix = 18000; p = 12; r = 0.32; c = 8; mat = @{} }
    )
  }
  Refonte = @{
    prix = @{ Charbon = 4; Soufre = 5; Quartz = 12; Argent = 28; Obsidienne = 35; Givrite = 50; Emeraude = 60; Rubis = 65; Lunarite = 110; Magmaite = 120; Diamant = 180; Orichalque = 220; Neantite = 320 }
    pv   = @{ Charbon = 2; Soufre = 3; Quartz = 4; Argent = 6; Obsidienne = 9; Givrite = 10; Emeraude = 14; Rubis = 15; Lunarite = 22; Magmaite = 24; Diamant = 34; Orichalque = 38; Neantite = 45 }
    pioches = @(
      @{ id = 'Bois'; prix = 0; p = 1; r = 0.6; c = 1; mat = @{} },
      @{ id = 'Pierre'; prix = 50; p = 1.4; r = 0.58; c = 2; mat = @{} },
      @{ id = 'Cuivre'; prix = 310; p = 1.6; r = 0.57; c = 3; mat = @{} },
      @{ id = 'Fer'; prix = 1500; p = 1.8; r = 0.56; c = 4; mat = @{} },
      @{ id = 'Quartz'; prix = 5400; p = 2.1; r = 0.54; c = 4; mat = @{} },
      @{ id = 'Givre'; prix = 15200; p = 2.4; r = 0.53; c = 5; mat = @{} },
      @{ id = 'Volcan'; prix = 48000; p = 3.2; r = 0.5; c = 6; mat = @{} },
      @{ id = 'Celeste'; prix = 125000; p = 4.5; r = 0.46; c = 7; mat = @{} },
      @{ id = 'Demon'; prix = 261000; p = 6; r = 0.42; c = 8; mat = @{} },
      @{ id = 'Neant'; prix = 661000; p = 8; r = 0.38; c = 8; mat = @{} },
      @{ id = 'Legende'; prix = 1322000; p = 12; r = 0.32; c = 8; mat = @{} }
    )
  }
}

function Get-Rendement($v, $couche, $pioche) {
  $m = $couche.m
  $somme = ($m.Values | Measure-Object -Sum).Sum
  $coupsCreuse = 1 / ($PAQUETS_PAR_COUP * $somme)
  $coupsCasse = 0; $valeur = 0; $bonus = 0
  foreach ($id in $m.Keys) {
    $part = $m[$id] / $somme
    $k = [math]::Ceiling($v.pv[$id] / $pioche.p)
    $coupsCasse += $part * $k
    $valeur += $part * $v.prix[$id]
    if ($k -ge 3) { $bonus += $part * 0.5 }
  }
  $secParMinerai = ($coupsCreuse + $coupsCasse) * $pioche.r * $SURCOUT
  $mineraisParHeure = 3600 / $secParMinerai * (1 + $bonus)
  return @{ piecesH = $mineraisParHeure * $valeur; mineraisH = $mineraisParHeure; parts = $m; somme = $somme }
}

foreach ($nom in @('Ancienne', 'Refonte')) {
  $v = $versions[$nom]
  Write-Output ""
  Write-Output "===== $nom ====="
  Write-Output ("{0,-9} {1,10} {2,12} {3,10} {4,10}" -f 'Pioche', 'Prix', 'Pieces/h', 'Duree(h)', 'Cumul(h)')
  $cumul = 0
  for ($i = 1; $i -lt $v.pioches.Count; $i++) {
    $avant = $v.pioches[$i - 1]
    $cible = $v.pioches[$i]
    # on mine dans la couche la plus profonde accessible avec la pioche actuelle
    $couche = $couches[$avant.c - 1]
    $r = Get-Rendement $v $couche $avant
    $heures = $cible.prix / $r.piecesH
    # minerais demandes : temps pour les trouver dans la couche courante ou la precedente
    foreach ($id in $cible.mat.Keys) {
      $meilleur = 0
      foreach ($c in $couches) {
        if ($c.n -le $avant.c -and $c.m.ContainsKey($id)) {
          $rr = Get-Rendement $v $c $avant
          $parH = $rr.mineraisH * $c.m[$id] / $rr.somme
          if ($parH -gt $meilleur) { $meilleur = $parH }
        }
      }
      if ($meilleur -gt 0) { $heures = [math]::Max($heures, $cible.mat[$id] / $meilleur) }
      else { $heures += 99 }
    }
    $cumul += $heures
    Write-Output ("{0,-9} {1,10} {2,12:N0} {3,10:N2} {4,10:N1}" -f $cible.id, $cible.prix, $r.piecesH, $heures, $cumul)
  }
}

# ===== Phase 5 : progression avec le cadeau du jour, le carnet, la renaissance et les offres Robux =====
# Les recompenses en pieces sont des "minutes de gains au palier de la pioche" : on les compte comme un multiplicateur
# du revenu de minage. Les minerais demandes par les pioches ne changent pas (le carnet en donne un peu : ignore ici).
$CADEAU_MIN_SEMAINE = 8 + 12 + 16 + 20 + 25 + 30 + 45     # Quotidien.server.lua
$CARNET_LIBRE_MIN = 295                                  # CarnetSaison.LIBRE (pieces)
$CARNET_DORE_MIN = 640                                   # CarnetSaison.DORE (pieces)
$CARNET_HEURES = 23                                      # XP totale du carnet ~ 23 h de jeu

function Get-DureeLegende($v, $mult) {
  $cumul = 0
  for ($i = 1; $i -lt $v.pioches.Count; $i++) {
    $avant = $v.pioches[$i - 1]; $cible = $v.pioches[$i]
    $r = Get-Rendement $v $couches[$avant.c - 1] $avant
    $heures = $cible.prix / ($r.piecesH * $mult)
    foreach ($id in $cible.mat.Keys) {
      $meilleur = 0
      foreach ($c in $couches) {
        if ($c.n -le $avant.c -and $c.m.ContainsKey($id)) {
          $rr = Get-Rendement $v $c $avant
          $parH = $rr.mineraisH * $c.m[$id] / $rr.somme
          if ($parH -gt $meilleur) { $meilleur = $parH }
        }
      }
      if ($meilleur -gt 0) { $heures = [math]::Max($heures, $cible.mat[$id] / $meilleur) } else { $heures += 99 }
    }
    $cumul += $heures
  }
  return $cumul
}

function Get-Multiplicateur($heuresJour, $bonusVente, $dore) {
  $minSemaine = $heuresJour * 7 * 60
  $heuresSaison = $heuresJour * 28
  $carnet = $CARNET_LIBRE_MIN + $(if ($dore) { $CARNET_DORE_MIN } else { 0 })
  $partCarnet = [math]::Min(1, $heuresSaison / $CARNET_HEURES)   # part du carnet terminee dans la saison
  return (1 + $bonusVente) + $CADEAU_MIN_SEMAINE / $minSemaine + $carnet * $partCarnet / ($heuresSaison * 60)
}

# ===== Surpuissance (30/11) : la descente jusqu'a sa couche va plus vite =====
# Une visite = descendre jusqu'a la couche de travail + remplir le sac + remonter vendre (RETOUR_S, fixe).
# Avant : 1 bloc par coup vers le bas (2 des le palier 4). Apres : CouchesMine.SURPUISSANCE selon l'avance de la pioche
# sur chaque couche traversee. Le temps de descente etait compte dans SURCOUT : on compare la duree d'une visite.
$EPAISSEURS = @(40, 45, 45, 40, 45, 40, 45, 38)          # m (= blocs) par couche (CouchesMine)
$SURPUISSANCE = @{ 1 = 2; 2 = 3; 3 = 4; 4 = 6; 5 = 6; 6 = 8 } # avance -> blocs vers le bas par coup
$SACS = @(50, 70, 100, 140, 190, 260, 350, 350, 350, 350, 350) # sac suppose a chaque rang de pioche
$RETOUR_S = 60

function Get-CoupsDescente($pioche, $nouveau) {
  $coups = 0
  for ($n = 1; $n -lt $pioche.c; $n++) {
    $base = $(if ($pioche.c -ge 4) { 2 } else { 1 })
    $prof = $base
    if ($nouveau) {
      $avance = [math]::Min(6, $pioche.c - $n)
      if ($avance -ge 1) { $prof = [math]::Max($base, $SURPUISSANCE[$avance]) }
    }
    $coups += [math]::Ceiling($EPAISSEURS[$n - 1] / $prof)
  }
  return $coups
}

Write-Output ""
Write-Output "===== Surpuissance : duree d'une visite (descente + sac plein + vente) ====="
Write-Output ("{0,-9} {1,12} {2,12} {3,10} {4,10} {5,8}" -f 'Pioche', 'Desc. avant', 'Desc. apres', 'Visite av.', 'Visite ap.', 'Gain')
$v = $versions['Refonte']
$cumulAvant = 0; $cumulApres = 0
for ($i = 1; $i -lt $v.pioches.Count; $i++) {
  $avant = $v.pioches[$i - 1]; $cible = $v.pioches[$i]
  $r = Get-Rendement $v $couches[$avant.c - 1] $avant
  $remplir = $SACS[$i - 1] / $r.mineraisH * 3600
  $dAvant = (Get-CoupsDescente $avant $false) * $avant.r
  $dApres = (Get-CoupsDescente $avant $true) * $avant.r
  $visiteAvant = $dAvant + $remplir + $RETOUR_S
  $visiteApres = $dApres + $remplir + $RETOUR_S
  $heures = $cible.prix / $r.piecesH
  $cumulAvant += $heures
  $cumulApres += $heures * $visiteApres / $visiteAvant
  Write-Output ("{0,-9} {1,10:N0} s {2,10:N0} s {3,8:N0} s {4,8:N0} s {5,7:P0}" -f $cible.id, $dAvant, $dApres, $visiteAvant, $visiteApres, (1 - $visiteApres / $visiteAvant))
}
Write-Output ("Legende : {0:N1} h avant, {1:N1} h avec la surpuissance (sans cadeau ni carnet)" -f $cumulAvant, $cumulApres)

Write-Output ""
Write-Output "===== Phase 5 : heures de jeu jusqu'a la Legende (refonte) ====="
Write-Output ("{0,-44} {1,8} {2,10} {3,10}" -f 'Profil', 'Mult.', 'Heures', 'Jours')
$profils = @(
  @{ nom = 'Gratuit, 1 h/jour'; h = 1; vente = 0; dore = $false },
  @{ nom = 'Gratuit, 3 h/jour'; h = 3; vente = 0; dore = $false },
  @{ nom = 'Gratuit, 1 h/jour, Renaissance I'; h = 1; vente = 0.1; dore = $false },
  @{ nom = 'VIP + voie doree, 1 h/jour'; h = 1; vente = 0.2; dore = $true },
  @{ nom = 'VIP + voie doree + vente x2 1 h/semaine, 1 h/j'; h = 1; vente = 0.2 + 1 / 7; dore = $true }
)
foreach ($pr in $profils) {
  $m = Get-Multiplicateur $pr.h $pr.vente $pr.dore
  $h = Get-DureeLegende $versions['Refonte'] $m
  Write-Output ("{0,-44} {1,8:N2} {2,10:N1} {3,10:N0}" -f $pr.nom, $m, $h, ($h / $pr.h))
}
