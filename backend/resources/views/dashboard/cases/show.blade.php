<x-dashboard-layout title="Dossier de vigilance" :referent="$referent" :school="$school">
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
                    {{ $caseFile->voice_count }} voix indépendantes ont déclenché l’ouverture de ce dossier. Ces élèves restent protégés : leurs témoignages ne sont lisibles que par vous, dans votre navigateur.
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

        <section aria-labelledby="local-decryption" class="mt-8 border border-lagoon/40 bg-lagoon/8 px-5 py-5">
            <div class="flex flex-wrap items-start justify-between gap-4">
                <div class="max-w-3xl">
                    <h2 id="local-decryption" class="text-sm font-bold text-abyss">Lire les témoignages — votre clé ne quitte jamais ce navigateur</h2>
                    <p class="mt-1 text-sm leading-6 text-ink/68">
                        Collez votre clé personnelle de déchiffrement : les témoignages sont lus <strong>uniquement dans ce navigateur</strong>, sans envoi au serveur ni stockage. L’intégrité de chaque témoignage est revérifiée automatiquement.
                    </p>
                </div>
                <form id="declic-decrypt-form" class="flex min-w-0 flex-1 flex-wrap items-center gap-3 sm:flex-nowrap xl:max-w-xl" autocomplete="off">
                    <label for="declic-private-key" class="sr-only">Clé personnelle de déchiffrement</label>
                    <input id="declic-private-key" type="password" spellcheck="false" autocomplete="off"
                           placeholder="Votre clé personnelle — jamais transmise"
                           class="min-w-0 flex-1 border-abyss/20 bg-paper px-3 py-2 font-mono text-xs text-ink focus:border-lagoon focus:ring-lagoon" />
                    <button type="submit" class="bg-abyss px-4 py-2 text-sm font-bold text-foam transition hover:bg-lagoon focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-lagoon">
                        Lire les témoignages
                    </button>
                </form>
            </div>
            <p id="declic-decrypt-status" class="mt-3 hidden text-sm font-semibold" role="status"></p>
        </section>

        <div class="mt-10 grid gap-10 xl:grid-cols-[minmax(0,1.5fr)_minmax(19rem,0.7fr)]">
            <section aria-labelledby="reports" class="min-w-0">
                <div class="flex items-end justify-between gap-6">
                    <div>
                        <h2 id="reports" class="font-display text-2xl font-semibold tracking-tight text-abyss">Signalements associés</h2>
                        <p class="mt-1 text-sm text-ink/60">{{ $reports->count() }} témoignage(s) lié(s) à ce dossier, encore scellés côté serveur.</p>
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
                                    <dt class="font-semibold text-ink/55">Pièces jointes</dt>
                                    <dd class="mt-1 font-sans text-2xl font-bold text-abyss">{{ $report->evidence_count }}</dd>
                                </div>
                                <div class="sm:col-span-2">
                                    <dt class="font-semibold text-ink/55">Détail des pièces jointes</dt>
                                    <dd class="mt-2">
                                        @if ($report->evidence->isEmpty())
                                            <p class="text-xs leading-5 text-ink/50">Aucune pièce déclarée pour ce signalement.</p>
                                        @else
                                            <ul class="space-y-2">
                                                @foreach ($report->evidence as $evidence)
                                                    <li class="flex flex-wrap items-center gap-x-4 gap-y-1 border border-abyss/12 bg-paper/60 px-3 py-2 text-xs">
                                                        <span class="font-bold uppercase tracking-wide text-lagoon">{{ match ($evidence->media_type->value) {
                                                            'audio' => 'Audio',
                                                            'video' => 'Vidéo',
                                                            'image' => 'Image',
                                                            default => 'Document',
                                                        } }}</span>
                                                        <span class="text-ink/70">{{ number_format($evidence->size_bytes / 1024, 1, ',', ' ') }} Ko · {{ $evidence->chunk_count }} fragment(s)</span>
                                                    </li>
                                                @endforeach
                                            </ul>
                                            <p class="mt-2 text-xs leading-5 text-ink/50">Les fichiers restent pour l’instant sur le téléphone de l’élève ; seule leur déclaration est suivie ici.</p>
                                        @endif
                                    </dd>
                                </div>
                            </dl>

                            <div class="hidden border-t border-lagoon/30 bg-lagoon/5 px-5 py-5" data-decrypted="{{ $report->id }}"></div>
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

    <script src="{{ asset('js/declic-decryptor.js') }}"></script>
    <script>
        window.declicEnvelopes = @json($envelopes);
    </script>
    <script>
    (function () {
        'use strict';
        const form = document.getElementById('declic-decrypt-form');
        const keyInput = document.getElementById('declic-private-key');
        const statusLine = document.getElementById('declic-decrypt-status');
        if (!form || typeof DeclicDecryptor === 'undefined') {
            return;
        }

        const mediaLabels = { audio: 'Audio', video: 'Vidéo', image: 'Image', document: 'Document' };
        const modeLabels = { speak: 'Parler', document: 'Documenter', report: 'Signaler' };

        function field(label, value) {
            const wrapper = document.createElement('div');
            const dt = document.createElement('p');
            dt.className = 'text-xs font-semibold uppercase tracking-wide text-ink/50';
            dt.textContent = label;
            const dd = document.createElement('p');
            dd.className = 'mt-1 text-sm leading-6 text-ink';
            dd.textContent = value;
            wrapper.append(dt, dd);
            return wrapper;
        }

        function renderDecrypted(container, result) {
            container.replaceChildren();
            const payload = result.payload;

            const badge = document.createElement('p');
            badge.className = result.commitmentValid
                ? 'inline-block bg-lagoon/15 px-2 py-1 text-xs font-bold text-lagoon'
                : 'inline-block bg-danger/15 px-2 py-1 text-xs font-bold text-danger';
            badge.textContent = result.commitmentValid
                ? 'Témoignage intact et authentique'
                : 'Attention : ce contenu ne correspond pas à son empreinte de contrôle';
            container.append(badge);

            const grid = document.createElement('div');
            grid.className = 'mt-4 grid gap-4 sm:grid-cols-2';
            grid.append(
                field('Date du témoignage', payload.created_at || 'inconnue'),
                field('Mode', modeLabels[payload.mode] || payload.mode || '—'),
                field('Alias de la cible', payload.target_alias || '—'),
                field('Destinataire choisi', payload.recipient || '—'),
            );
            container.append(grid);

            const narrativeLabel = document.createElement('p');
            narrativeLabel.className = 'mt-4 text-xs font-semibold uppercase tracking-wide text-ink/50';
            narrativeLabel.textContent = 'Témoignage';
            const narrative = document.createElement('blockquote');
            narrative.className = 'mt-1 whitespace-pre-wrap border-l-2 border-lagoon pl-4 text-sm leading-6 text-ink';
            narrative.textContent = payload.narrative || '';
            container.append(narrativeLabel, narrative);

            const attachments = Array.isArray(payload.attachments) ? payload.attachments : [];
            if (attachments.length > 0) {
                const label = document.createElement('p');
                label.className = 'mt-4 text-xs font-semibold uppercase tracking-wide text-ink/50';
                label.textContent = 'Pièces déclarées dans l’enveloppe';
                const list = document.createElement('ul');
                list.className = 'mt-1 space-y-1 text-xs text-ink/70';
                for (const item of attachments) {
                    const li = document.createElement('li');
                    const kind = mediaLabels[item.media_type] || item.media_type || 'Pièce';
                    const size = typeof item.size_bytes === 'number' ? ' · ' + (item.size_bytes / 1024).toFixed(1) + ' Ko' : '';
                    li.textContent = kind + size;
                    list.append(li);
                }
                container.append(label, list);
            }
        }

        form.addEventListener('submit', async function (event) {
            event.preventDefault();
            const privateKey = keyInput.value.trim();
            statusLine.classList.remove('hidden', 'text-danger', 'text-lagoon');

            if (!privateKey) {
                statusLine.classList.add('text-danger');
                statusLine.textContent = 'Collez d’abord votre clé personnelle de déchiffrement.';
                return;
            }

            let decrypted = 0;
            let failures = 0;
            for (const [reportId, envelope] of Object.entries(window.declicEnvelopes || {})) {
                const container = document.querySelector('[data-decrypted="' + reportId + '"]');
                if (!container) {
                    continue;
                }
                try {
                    const result = await DeclicDecryptor.decryptReport(envelope, privateKey);
                    container.classList.remove('hidden');
                    renderDecrypted(container, result);
                    decrypted += 1;
                } catch (error) {
                    failures += 1;
                }
            }

            keyInput.value = '';
            if (decrypted > 0) {
                statusLine.classList.add('text-lagoon');
                statusLine.textContent = decrypted + ' témoignage(s) lisible(s) ci-dessous. La clé a été effacée du formulaire.';
            } else {
                statusLine.classList.add('text-danger');
                statusLine.textContent = 'Aucun témoignage lisible : cette clé ne correspond pas aux destinataires de ce dossier.';
            }
        });
    })();
    </script>
</x-dashboard-layout>
