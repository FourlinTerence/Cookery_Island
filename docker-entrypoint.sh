#!/bin/sh
set -e

# =====================================================
# Script d'entrée Docker (Entrypoint)
# Exécuté au démarrage du conteneur sur Render
# =====================================================

echo "==> Démarrage du conteneur Cookery Island..."

# Exécution automatique des migrations Doctrine si DATABASE_URL est défini
if [ -n "$DATABASE_URL" ]; then
    echo "==> Exécution des migrations Doctrine..."
    php bin/console doctrine:migrations:migrate --no-interaction --all-or-nothing
    echo "==> Migrations terminées avec succès !"
fi

# Exécution de la commande principale du conteneur (apache2-foreground)
exec "$@"
