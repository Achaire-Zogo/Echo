<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Accès conseiller d’orientation · Déclic</title>
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="declic-atmosphere min-h-screen font-sans text-ink antialiased">
    <main class="grid min-h-screen lg:grid-cols-[minmax(22rem,0.9fr)_minmax(0,1.1fr)]">
        <section class="flex items-center bg-abyss px-6 py-10 text-foam sm:px-10 lg:px-14">
            <div class="rise-in mx-auto w-full max-w-md">
                <div class="flex items-center gap-4">
                    <span class="declic-mark" aria-hidden="true"></span>
                    <div>
                        <p class="font-display text-5xl font-semibold tracking-tight">Déclic</p>
                        <p class="mt-1 text-sm text-foam/65">accès réservé aux conseillers d’orientation</p>
                    </div>
                </div>

                <div class="declic-line my-10"></div>

                <h1 class="font-display text-3xl font-semibold leading-tight tracking-tight">
                    Voir l’état des dossiers sans exposer les élèves.
                </h1>
                <p class="mt-5 max-w-md text-base leading-7 text-foam/72">
                    Le serveur ne possède pas les clés des témoignages. Votre jeton ouvre seulement la vue opérationnelle de votre établissement.
                </p>
            </div>
        </section>

        <section class="flex items-center px-6 py-10 sm:px-10 lg:px-14">
            <div class="rise-in mx-auto w-full max-w-md">
                <h2 class="font-display text-2xl font-semibold tracking-tight text-abyss">Ouvrir une session</h2>
                <p class="mt-2 text-sm leading-6 text-ink/65">
                    Collez le jeton généré par l’administrateur. Il n’est ni affiché ni conservé en clair par le serveur.
                </p>

                <form method="POST" action="{{ route('dashboard.login.store') }}" class="mt-8 space-y-5">
                    @csrf
                    <div>
                        <label for="token" class="text-sm font-semibold text-abyss">Jeton du conseiller</label>
                        <input
                            id="token"
                            name="token"
                            type="password"
                            required
                            minlength="32"
                            maxlength="128"
                            autocomplete="off"
                            class="mt-2 w-full border-0 border-b-2 border-abyss/25 bg-transparent px-0 py-3 text-lg tracking-wide outline-none transition focus:border-lagoon focus:ring-0"
                            placeholder="64 caractères"
                        >
                        @error('token')
                            <p class="mt-2 text-sm font-semibold text-danger">{{ $message }}</p>
                        @enderror
                    </div>

                    <button type="submit" class="w-full bg-abyss px-5 py-3 text-sm font-bold text-foam transition hover:bg-lagoon focus-visible:outline-2 focus-visible:outline-offset-3 focus-visible:outline-lagoon">
                        Accéder au tableau de vigilance
                    </button>
                </form>

                <div class="mt-10 border-l-2 border-signal/60 pl-4 text-sm leading-6 text-ink/68">
                    <strong class="font-semibold text-ink">Rappel de sécurité.</strong>
                    Chaque consultation de dossier est inscrite dans un journal d’audit chaîné. Ne partagez jamais votre jeton.
                </div>
            </div>
        </section>
    </main>
</body>
</html>
