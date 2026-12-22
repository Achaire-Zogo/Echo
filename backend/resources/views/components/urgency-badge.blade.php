@props(['urgency'])

@php
    $value = $urgency instanceof \BackedEnum ? $urgency->value : $urgency;
    $label = match ($value) {
        'standard' => 'Standard',
        'serious' => 'Grave',
        'immediate' => 'Danger immédiat',
        default => $value,
    };
    $classes = match ($value) {
        'standard' => 'border-reed/30 bg-reed/10 text-reed',
        'serious' => 'border-signal/35 bg-signal/10 text-signal',
        'immediate' => 'border-danger/40 bg-danger/10 text-danger',
        default => 'border-ink/20 bg-ink/5 text-ink/70',
    };
@endphp

<span {{ $attributes->merge(['class' => 'inline-flex items-center gap-2 border px-2 py-1 text-xs font-semibold '.$classes]) }}>
    @if ($value === 'immediate')
        <span class="urgent-dot inline-block h-1.5 w-1.5 rounded-full bg-danger" aria-hidden="true"></span>
    @endif
    {{ $label }}
</span>
