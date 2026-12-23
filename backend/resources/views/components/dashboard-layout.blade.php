@props([
    'title' => 'Tableau de vigilance',
    'referent' => null,
    'school' => null,
])

<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>{{ $title }} · Déclic</title>
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="declic-atmosphere min-h-screen font-sans text-ink antialiased">
    <div class="min-h-screen lg:grid lg:grid-cols-[17.5rem_minmax(0,1fr)]">
        <aside class="hidden border-r border-white/10 bg-abyss text-foam lg:sticky lg:top-0 lg:flex lg:h-screen lg:flex-col lg:justify-between">
            <div>
                <a href="{{ route('dashboard.index') }}" class="flex items-center gap-4 border-b border-white/10 px-6 py-6 focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-foam">
                    <span class="declic-mark" aria-hidden="true"></span>
                    <span>
                        <span class="block font-display text-3xl font-semibold leading-none tracking-tight">Déclic</span>
                        <span class="mt-1 block text-sm text-foam/65">vigilance scolaire</span>
                    </span>
                </a>

                <nav class="px-6 py-8" aria-label="Navigation principale">
                    <a href="{{ route('dashboard.index') }}" class="group flex items-center justify-between py-3 text-sm font-semibold text-foam focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-foam">
                        Tableau de vigilance
                        <span class="h-px w-8 bg-foam/35 transition-all group-hover:w-12 group-hover:bg-foam"></span>
                    </a>
                    <p class="mt-8 max-w-44 text-sm leading-6 text-foam/60">
                        Les témoignages restent chiffrés. Cette interface organise les dossiers sans détenir les clés.
                    </p>
                </nav>
            </div>

            <div class="border-t border-white/10 px-6 py-6">
                <p class="text-xs font-semibold text-foam/50">Établissement</p>
                <p class="mt-1 text-sm font-semibold">{{ $school?->name ?? 'Non identifié' }}</p>
                <p class="mt-4 text-xs font-semibold text-foam/50">Session</p>
                <p class="mt-1 text-sm">{{ $referent?->display_name ?? 'Conseiller d’orientation' }}</p>
                <form method="POST" action="{{ route('dashboard.logout') }}" class="mt-5">
                    @csrf
                    <button type="submit" class="w-full border border-foam/25 px-4 py-2 text-sm font-semibold text-foam transition hover:border-foam/60 hover:bg-foam/10 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-foam">
                        Fermer la session
                    </button>
                </form>
            </div>
        </aside>

        <div class="min-w-0">
            <header class="sticky top-0 z-20 border-b border-abyss/10 bg-shell/90 backdrop-blur lg:hidden">
                <div class="flex items-center justify-between gap-4 px-5 py-4">
                    <a href="{{ route('dashboard.index') }}" class="flex items-center gap-3">
                        <span class="grid h-9 w-9 place-items-center rounded-full border border-abyss/30 font-display text-xl font-semibold text-abyss">É</span>
                        <span class="font-display text-xl font-semibold text-abyss">Déclic</span>
                    </a>
                    <form method="POST" action="{{ route('dashboard.logout') }}">
                        @csrf
                        <button type="submit" class="border border-abyss/25 px-3 py-1.5 text-xs font-semibold text-abyss">Quitter</button>
                    </form>
                </div>
            </header>

            <main class="rise-in min-w-0 px-5 py-6 sm:px-8 lg:px-10 lg:py-8">
                {{ $slot }}
            </main>
        </div>
    </div>
</body>
</html>
