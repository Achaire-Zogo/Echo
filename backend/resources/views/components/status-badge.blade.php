@props(['status'])

@php
    $value = $status instanceof \BackedEnum ? $status->value : $status;
    $label = match ($value) {
        'new' => 'Nouveau',
        'reviewing' => 'En lecture',
        'in_progress' => 'Prise en charge',
        'escalated' => 'Escaladé',
        'closed' => 'Clôturé',
        default => $value,
    };
    $classes = match ($value) {
        'new' => 'border-slateblue/30 bg-slateblue/10 text-slateblue',
        'reviewing' => 'border-signal/35 bg-signal/10 text-signal',
        'in_progress' => 'border-lagoon/35 bg-lagoon/10 text-lagoon',
        'escalated' => 'border-danger/35 bg-danger/10 text-danger',
        'closed' => 'border-ink/20 bg-ink/5 text-ink/70',
        default => 'border-ink/20 bg-ink/5 text-ink/70',
    };
@endphp

<span {{ $attributes->merge(['class' => 'inline-flex items-center border px-2 py-1 text-xs font-semibold '.$classes]) }}>
    {{ $label }}
</span>
