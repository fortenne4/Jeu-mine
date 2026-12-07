// Relais Cloudflare Worker pour les favoris publics de Mine Kingdom.
const UNIVERS = 10778593185;
const PAGES_MAX = 10;

function repondre(statut, corps) {
    return Response.json(corps, {
        status: statut,
        headers: { "Cache-Control": "no-store" },
    });
}

export default {
    async fetch(requete, environnement) {
        if (requete.method !== "POST") {
            return repondre(405, { erreur: "methode" });
        }
        const secret = environnement.RECOMPENSES_FAVORIS;
        if (!secret || requete.headers.get("Authorization") !== `Bearer ${secret}`) {
            return repondre(401, { erreur: "autorisation" });
        }

        try {
            const { joueur } = await requete.json();
            if (!Number.isSafeInteger(joueur) || joueur <= 0) {
                return repondre(400, { erreur: "joueur" });
            }
            const url = new URL(`https://games.roblox.com/v2/users/${joueur}/favorite/games`);
            url.searchParams.set("limit", "50");
            url.searchParams.set("sortOrder", "Desc");
            for (let page = 0; page < PAGES_MAX; page += 1) {
                const reponse = await fetch(url, {
                    redirect: "error",
                    signal: AbortSignal.timeout(3000),
                });
                if (!reponse.ok) {
                    break;
                }
                const resultat = await reponse.json();
                if (resultat.data.some((jeu) => jeu.id === UNIVERS)) {
                    return repondre(200, { favori: true });
                }
                if (resultat.nextPageCursor === null) {
                    return repondre(200, { favori: false });
                }
                if (typeof resultat.nextPageCursor !== "string" || !resultat.nextPageCursor) {
                    break;
                }
                url.searchParams.set("cursor", resultat.nextPageCursor);
            }
        } catch {
            return repondre(503, { erreur: "verification" });
        }
        return repondre(503, { erreur: "verification" });
    },
};
