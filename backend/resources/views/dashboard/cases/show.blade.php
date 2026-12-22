<x-dashboard-layout title="Dossier référent" :referent="$referent" :school="$school">
    <div class="mx-auto max-w-7xl">
        <nav class="mb-6" aria-label="Fil d’Ariane">
            <a href="{{ route('dashboard.index') }}" class="inline-flex items-center gap-3 text-sm font-semibold text-lagoon focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-lagoon">
                <span class="h-px w-8 bg-lagoon" aria-hidden="true"></span>
                Retour au tableau
            </a>
        </nav>

        <header class="grid gap-8 border-b border-abyss/15 pb-7 xl:grid-cols-[minmax(0,1fr)_22rem] xl:items-end">
            <div>
                <div class="flex flex-wrap items-center gap-2">
                    <x-status-badge :status="$caseFile->status" />
                    <x-urgency-badge :urgency="$caseFile->urgency_level" />
                </div>
                <h1 class="mt-4 font-display text-4xl font-semibold tracking-tight text-abyss sm:text-5xl">
                    Dossier <span class="font-sans tracking-normal">{{ \Illuminate\Support\Str::upper(\Illuminate\Support\Str::substr($caseFile->id, -8)) }}</span>
                </h1>
                <p class="mt-4 max-w-2xl text-base leading-7 text-ink/68">
                    {{ $caseFile->voice_count }} voix indépendantes ont déclenché l’ouverture de ce dossier. Les victimes restent séparées du contenu et les signalements demeurent chiffrés.
                </p>
            </div>

            <form method="POST" action="{{ route('dashboard.cases.status.update', $caseFile) }}" class="border border-abyss/15 bg-paper/72 p-5">
                @csrf
                <label for="status" class="text-sm font-semibold text-abyss">Faire avancer le dossier</label>
                <div class="mt-3 flex gap-3">
                    <select id="status" name="status" class="min-w-0 flex-1 border-abyss/20 bg-paper text-sm font-semibold text-ink focus:border-lagoon focus:ring-lagoon">
                        @foreach (\App\Enums\CaseStatus::cases() as $status)
                            <option value="{{ $status->value }}" @selected($caseFile->status === $status)>
                                {{ match ($status->value) {
                                    'new' => 'Nouveau',
                                    'reviewing' => 'En lecture',
                                    'in_progress' => 'Prise en charge',
                                    'escalated' => 'Escaladé',
                                    'closed' => 'Clôturé',
                                    default => $status->value,
                                } }}
                            </option>
                        @endforeach
                    </select>
                    <button type="submit" class="bg-abyss px-4 py-2 text-sm font-bold text-foam transition hover:bg-lagoon focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-lagoon">
                        Mettre à jour
                    </button>
                </div>
                @error('status')
                    <p class="mt-2 text-sm font-semibold text-danger">{{ $message }}</p>
                @enderror
                <p class="mt-3 text-xs leading-5 text-ink/55">
                    Chaque changement est horodaté et ajouté au journal d’audit.
                </p>
            </form>
        </header>

        @if (session('status'))
            <div class="mt-6 border-l-2 border-lagoon bg-lagoon/10 px-4 py-3 text-sm font-semibold text-lagoon" role="status">
                {{ session('status') }}
            </div>
        @endif

        <div class="mt-8 border-l-2 border-signal/70 bg-signal/8 px-5 py-4">
            <p class="text-sm font-semibold text-ink">Contenu non déchiffrable côté serveur</p>
            <p class="mt-1 max-w-3xl text-sm leading-6 text-ink/68">
                Ce tableau expose uniquement les métadonnées nécessaires au suivi. La lecture d’un témoignage exigera la clé privée du référent dans un outil de déchiffrement séparé.
            </p>
        </div>

        <div class="mt-10 grid gap-10 xl:grid-cols-[minmax(0,1.5fr)_minmax(19rem,0.7fr)]">
            <section aria-labelledby="reports" class="min-w-0">
                <div class="flex items-end justify-between gap-6">
                    <div>
                        <h2 id="reports" class="font-display text-2xl font-semibold tracking-tight text-abyss">Signalements associés</h2>
                        <p class="mt-1 text-sm text-ink/60">{{ $reports->count() }} enveloppes chiffrées partagent la même empreinte de recoupement.</p>
                    </div>
                </div>

                <div class="mt-5 space-y-5">
                    @forelse ($reports as $report)
                        <article class="border border-abyss/15 bg-paper/70">
                            <div class="flex flex-wrap items-center justify-between gap-3 border-b border-abyss/10 px-5 py-4">
                                <div class="flex flex-wrap items-center gap-2">
                                    <x-urgency-badge :urgency="$report->urgency_level" />
                                    <x-report-status-badge :status="$report->status" />
                                </div>
                                <p class="text-xs font-semibold text-ink/52">reçu le {{ $report->received_at?->format('d/m/Y à H:i') }}</p>
                            </div>

                            <dl class="grid gap-x-8 gap-y-4 px-5 py-5 text-sm sm:grid-cols-2">
                                <div>
                                    <dt class="font-semibold text-ink/55">Référence client</dt>
                                    <dd class="mt-1 break-all font-mono text-xs text-ink">{{ $report->client_report_id }}</dd>
                                </div>
                                <div>
                                    <dt class="font-semibold text-ink/55">Pièces jointes</dt>
                                    <dd class="mt-1 font-sans text-2xl font-bold text-abyss">{{ $report->evidence_count }}</dd>
                                </div>
                                <div class="sm:col-span-2">
                                    <dt class="font-semibold text-ink/55">Preuve d’intégrité du contenu</dt>
                                    <dd class="mt-1 break-all font-mono text-xs leading-5 text-ink/78">{{ substr($report->content_commitment, 0, 16).'…'.substr($report->content_commitment, -10) }}</dd>
                                </div>
                                <div class="sm:col-span-2">
                                    <dt class="font-semibold text-ink/55">Nonce de l’enveloppe</dt>
                                    <dd class="mt-1 break-all font-mono text-xs leading-5 text-ink/55">{{ substr($report->payload_nonce, 0, 12).'…'.substr($report->payload_nonce, -8) }}</dd>
                                </div>
                            </dl>
                        </article>
                    @empty
                        <div class="border border-abyss/15 bg-paper/70 px-5 py-8">
                            <p class="font-semibold text-abyss">Aucun signalement n’est encore rattaché à ce dossier.</p>
                        </div>
                    @endforelse
                </div>
            </section>

            <aside class="space-y-10">
                <section aria-labelledby="timeline">
                    <h2 id="timeline" class="font-display text-2xl font-semibold tracking-tight text-abyss">Trajectoire du dossier</h2>
                    <ol class="mt-5 border-l border-abyss/20 pl-5">
                        @forelse ($caseFile->statusEvents as $event)
                            <li class="relative pb-6 last:pb-0">
                                <span class="absolute -left-[1.68rem] top-1 h-2.5 w-2.5 rounded-full bg-lagoon" aria-hidden="true"></span>
                                <x-status-badge :status="$event->status" />
                                <p class="mt-2 text-sm font-semibold text-ink">{{ $event->created_at?->format('d/m/Y à H:i') }}</p>
                                <p class="mt-1 text-xs text-ink/55">acteur : {{ $event->actor_label ?? 'système' }}</p>
                                @if ($event->note_ciphertext)
                                    <p class="mt-2 border-l border-abyss/20 pl-3 text-xs leading-5 text-ink/60">
                                        Une note chiffrée est associée à cette étape.
                                    </p>
                                @endif
                            </li>
                        @empty
                            <li class="text-sm text-ink/60">Aucune étape enregistrée.</li>
                        @endforelse
                    </ol>
                </section>

                <section aria-labelledby="technical" class="border border-abyss/15 bg-paper/70 p-5">
                    <h2 id="technical" class="font-display text-2xl font-semibold tracking-tight text-abyss">Repères techniques</h2>
                    <dl class="mt-4 space-y-4 text-sm">
                        <div>
                            <dt class="font-semibold text-ink/55">Ouverture</dt>
                            <dd class="mt-1 text-ink">{{ $caseFile->opened_at?->format('d/m/Y à H:i') }}</dd>
                        </div>
                        <div>
                            <dt class="font-semibold text-ink/55">Empreinte de recoupement</dt>
                            <dd class="mt-1 break-all font-mono text-xs leading-5 text-ink/70">{{ substr($caseFile->correlation_fingerprint, 0, 16).'…'.substr($caseFile->correlation_fingerprint, -10) }}</dd>
                        </div>
                    </dl>
                </section>

                <section aria-labelledby="case-audit" class="border-t-2 border-abyss pt-5">
                    <h2 id="case-audit" class="font-display text-2xl font-semibold tracking-tight text-abyss">Audit récent</h2>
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
