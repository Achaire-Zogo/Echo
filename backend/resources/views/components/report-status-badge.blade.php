@props(['status'])

@php
    $value = $status instanceof \BackedEnum ? $status->value : $status;
    $label = match ($value) {
        'sealed' => 'Scellé',
        'released' => 'Libéré',
        'archived' => 'Archivé',
        default => $value,
    };
    $classes = match ($value) {
        'sealed' => 'border-reed/30 bg-reed/10 text-reed',
        'released' => 'border-lagoon/35 bg-lagoon/10 text-lagoon',
        'archived' => 'border-ink/20 bg-ink/5 text-ink/70',
        default => 'border-ink/20 bg-ink/5 text-ink/70',
    };
@endphp

<span {{ $attributes->merge(['class' => 'inline-flex items-center border px-2 py-1 text-xs font-semibold '.$classes]) }}>
    {{ $label }}
</span>
