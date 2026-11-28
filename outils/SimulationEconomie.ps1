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
    prix = @{ Charbon = 1; Soufre = 2; Quartz = 3; Argent = 7; Obsidienne = 10; Givrite = 12; Emeraude = 18; Rubis = 20; Lunarite = 28; Magmaite = 32; Diamant = 45; Orichalque = 55; Neantite = 65 }
    pv   = @{ Charbon = 2; Soufre = 3; Quartz = 4; Argent = 6; Obsidienne = 9; Givrite = 10; Emeraude = 14; Rubis = 15; Lunarite = 22; Magmaite = 24; Diamant = 34; Orichalque = 38; Neantite = 45 }
    pioches = @(
      @{ id = 'Bois'; prix = 0; p = 1; r = 0.6; c = 1; mat = @{} },
      @{ id = 'Pierre'; prix = 150; p = 1.4; r = 0.58; c = 2; mat = @{} },
      @{ id = 'Cuivre'; prix = 600; p = 1.6; r = 0.57; c = 3; mat = @{ Quartz = 12 } },
      @{ id = 'Fer'; prix = 1800; p = 1.8; r = 0.56; c = 4; mat = @{ Argent = 15 } },
      @{ id = 'Quartz'; prix = 3500; p = 2.1; r = 0.54; c = 4; mat = @{ Quartz = 30; Obsidienne = 8 } },
      @{ id = 'Givre'; prix = 8000; p = 2.4; r = 0.53; c = 5; mat = @{ Obsidienne = 15; Givrite = 12 } },
      @{ id = 'Volcan'; prix = 20000; p = 3.2; r = 0.5; c = 6; mat = @{ Givrite = 25; Rubis = 10 } },
      @{ id = 'Celeste'; prix = 50000; p = 4.5; r = 0.46; c = 7; mat = @{ Emeraude = 15; Lunarite = 10 } },
      @{ id = 'Demon'; prix = 80000; p = 6; r = 0.42; c = 8; mat = @{ Magmaite = 20; Diamant = 6 } },
      @{ id = 'Neant'; prix = 160000; p = 8; r = 0.38; c = 8; mat = @{ Diamant = 15; Orichalque = 10 } },
      @{ id = 'Legende'; prix = 320000; p = 12; r = 0.32; c = 8; mat = @{ Orichalque = 15; Neantite = 12 } }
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
