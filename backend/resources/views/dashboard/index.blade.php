<x-dashboard-layout title="Tableau de vigilance" :referent="$referent" :school="$school">
    <div class="mx-auto max-w-7xl">
        <header class="flex flex-col gap-6 border-b border-abyss/15 pb-7 xl:flex-row xl:items-end xl:justify-between">
            <div class="max-w-2xl">
                <p class="text-sm font-semibold text-lagoon">{{ $school->name }}</p>
                <h1 class="mt-2 font-display text-4xl font-semibold tracking-tight text-abyss sm:text-5xl">
                    Tableau de vigilance
                </h1>
                <p class="mt-4 max-w-xl text-base leading-7 text-ink/68">
                    Vue opérationnelle des dossiers, du coffre et du journal d’audit. Le contenu des témoignages n’est jamais rendu ici.
                </p>
            </div>

            <div class="grid min-w-64 grid-cols-2 border border-abyss/15 bg-paper/70">
                <div class="border-r border-abyss/15 px-5 py-4">
                    <p class="text-xs font-semibold text-ink/55">Danger immédiat</p>
                    <p class="mt-1 font-display text-4xl font-semibold text-danger">{{ $statistics['immediate_cases'] }}</p>
                </div>
                <div class="px-5 py-4">
                    <p class="text-xs font-semibold text-ink/55">Journal d’audit</p>
                    <p class="mt-2 flex items-center gap-2 text-sm font-bold {{ $auditChainValid ? 'text-lagoon' : 'text-danger' }}">
                        <span class="h-2 w-2 rounded-full {{ $auditChainValid ? 'bg-lagoon' : 'bg-danger' }}" aria-hidden="true"></span>
                        {{ $auditChainValid ? 'chaîne globale valide' : 'chaîne globale invalide' }}
                    </p>
                </div>
            </div>
        </header>

        @if (session('status'))
            <div class="mt-6 border-l-2 border-lagoon bg-lagoon/10 px-4 py-3 text-sm font-semibold text-lagoon" role="status">
                {{ session('status') }}
            </div>
        @endif

        <section aria-labelledby="situation" class="mt-8">
            <div class="flex items-end justify-between gap-6">
                <h2 id="situation" class="font-display text-2xl font-semibold tracking-tight text-abyss">Situation actuelle</h2>
                <p class="hidden text-sm text-ink/55 sm:block">seuil collectif : {{ $school->testimony_threshold }} voix indépendantes</p>
            </div>

            <dl class="mt-5 grid border-y border-abyss/15 sm:grid-cols-2 xl:grid-cols-4">
                <div class="border-b border-abyss/10 px-1 py-5 sm:border-r xl:border-b-0">
                    <dt class="text-sm font-semibold text-ink/55">Dossiers actifs</dt>
                    <dd class="mt-2 font-display text-5xl font-semibold text-abyss">{{ $statistics['active_cases'] }}</dd>
                </div>
                <div class="border-b border-abyss/10 px-1 py-5 sm:pl-6 xl:border-r xl:border-b-0">
                    <dt class="text-sm font-semibold text-ink/55">Nouveaux dossiers</dt>
                    <dd class="mt-2 font-display text-5xl font-semibold text-slateblue">{{ $statistics['new_cases'] }}</dd>
                </div>
                <div class="border-b border-abyss/10 px-1 py-5 sm:border-r sm:border-b-0">
                    <dt class="text-sm font-semibold text-ink/55">Signalements cette semaine</dt>
                    <dd class="mt-2 font-display text-5xl font-semibold text-lagoon">{{ $statistics['reports_this_week'] }}</dd>
                </div>
                <div class="px-1 py-5 sm:pl-6">
                    <dt class="text-sm font-semibold text-ink/55">Témoignages scellés</dt>
                    <dd class="mt-2 font-display text-5xl font-semibold text-reed">{{ $statistics['sealed_reports'] }}</dd>
                </div>
            </dl>
        </section>

        <div class="mt-10 grid gap-10 xl:grid-cols-[minmax(0,1.55fr)_minmax(20rem,0.75fr)]">
            <section aria-labelledby="cases" class="min-w-0">
                <div class="flex items-end justify-between gap-6">
                    <div>
                        <h2 id="cases" class="font-display text-2xl font-semibold tracking-tight text-abyss">Dossiers à traiter</h2>
                        <p class="mt-1 text-sm text-ink/60">Triés par ouverture récente. Aucun contenu chiffré n’est affiché.</p>
                    </div>
                </div>

                <div class="mt-5 border-t border-abyss/15">
                    @forelse ($caseFiles as $caseFile)
                        <a href="{{ route('dashboard.cases.show', $caseFile) }}" class="case-row group grid gap-4 border-b border-abyss/15 px-1 py-5 focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-lagoon md:grid-cols-[minmax(0,1fr)_auto] md:items-center">
                            <div class="min-w-0">
                                <div class="flex flex-wrap items-center gap-2">
                                    <x-status-badge :status="$caseFile->status" />
                                    <x-urgency-badge :urgency="$caseFile->urgency_level" />
                                </div>
                                <p class="mt-3 font-semibold text-abyss">
                                    Dossier {{ \Illuminate\Support\Str::upper(\Illuminate\Support\Str::substr($caseFile->id, -8)) }}
                                </p>
                                <p class="mt-1 text-sm text-ink/60">
                                    {{ $caseFile->voice_count }} voix indépendantes ·
                                    {{ $reportCountsByFingerprint->get($caseFile->correlation_fingerprint, 0) }} signalements chiffrés ·
                                    ouvert le {{ $caseFile->opened_at?->format('d/m/Y à H:i') }}
                                </p>
                            </div>
                            <div class="flex items-center gap-3 text-sm font-semibold text-lagoon md:justify-end">
                                Examiner
                                <span class="h-px w-8 bg-lagoon transition-all group-hover:w-12" aria-hidden="true"></span>
                            </div>
                        </a>
                    @empty
                        <div class="border-b border-abyss/15 px-1 py-10">
                            <p class="font-display text-2xl font-semibold text-abyss">Aucun dossier ouvert</p>
                            <p class="mt-2 max-w-lg text-sm leading-6 text-ink/62">
                                Les signalements scellés resteront inaccessibles jusqu’au seuil collectif ou à une urgence définie.
                            </p>
                        </div>
                    @endforelse
                </div>

                @if ($caseFiles->hasPages())
                    <div class="mt-6">
                        {{ $caseFiles->links() }}
                    </div>
                @endif
            </section>

            <aside class="space-y-10">
                <section aria-labelledby="vault" class="border border-abyss/15 bg-paper/68 p-6">
                    <h2 id="vault" class="font-display text-2xl font-semibold tracking-tight text-abyss">Coffre à témoignages</h2>
                    <dl class="mt-5 space-y-4 text-sm">
                        <div class="flex items-center justify-between border-b border-abyss/10 pb-3">
                            <dt class="text-ink/60">Scellés</dt>
                            <dd class="font-display text-2xl font-semibold text-reed">{{ $statistics['sealed_reports'] }}</dd>
                        </div>
                        <div class="flex items-center justify-between border-b border-abyss/10 pb-3">
                            <dt class="text-ink/60">Libérés vers des dossiers</dt>
                            <dd class="font-display text-2xl font-semibold text-lagoon">{{ $statistics['released_reports'] }}</dd>
                        </div>
                        <div class="flex items-center justify-between border-b border-abyss/10 pb-3">
                            <dt class="text-ink/60">Pièces déclarées</dt>
                            <dd class="font-display text-2xl font-semibold text-abyss">{{ $statistics['evidence_count'] }}</dd>
                        </div>
                        <div class="flex items-center justify-between">
                            <dt class="text-ink/60">Clés référents actives</dt>
                            <dd class="font-display text-2xl font-semibold text-abyss">{{ $statistics['active_keys'] }}</dd>
                        </div>
                    </dl>
                </section>

                <section aria-labelledby="distribution">
                    <h2 id="distribution" class="font-display text-2xl font-semibold tracking-tight text-abyss">Répartition des statuts</h2>
                    <div class="mt-5 space-y-4">
                        @foreach (\App\Enums\CaseStatus::cases() as $status)
                            @php
                                $count = (int) $statusCounts->get($status->value, 0);
                                $total = max(1, (int) $statusCounts->sum());
                                $width = $count === 0 ? 0 : max(6, (int) round(($count / $total) * 100));
                            @endphp
                            <div>
                                <div class="flex items-center justify-between text-sm">
                                    <x-status-badge :status="$status" />
                                    <span class="font-semibold text-ink/70">{{ $count }}</span>
                                </div>
                                <div class="mt-2 h-1.5 bg-abyss/10" aria-hidden="true">
                                    <div class="h-full bg-lagoon" style="width: {{ $width }}%"></div>
                                </div>
                            </div>
                        @endforeach
                    </div>
                </section>

                <section aria-labelledby="audit" class="border-t-2 border-abyss pt-5">
                    <div class="flex items-center justify-between gap-4">
                        <h2 id="audit" class="font-display text-2xl font-semibold tracking-tight text-abyss">Audit récent</h2>
                        <span class="text-xs font-bold {{ $auditChainValid ? 'text-lagoon' : 'text-danger' }}">
                            {{ $auditChainValid ? 'intègre' : 'à vérifier' }}
                        </span>
                    </div>
                    <ol class="mt-5 space-y-4">
                        @forelse ($auditEntries as $entry)
                            <li class="grid grid-cols-[3rem_minmax(0,1fr)] gap-3 text-sm">
                                <span class="font-mono text-xs text-ink/45">#{{ $entry->sequence }}</span>
                                <div class="min-w-0">
                                    <p class="truncate font-semibold text-ink"><x-audit-event :event="$entry->event" /></p>
                                    <p class="mt-0.5 text-xs text-ink/52">{{ $entry->created_at?->format('d/m/Y à H:i') }}</p>
                                </div>
                            </li>
                        @empty
                            <li class="text-sm text-ink/60">Aucun événement enregistré.</li>
                        @endforelse
                    </ol>
                </section>
            </aside>
        </div>
    </div>
</x-dashboard-layout>
