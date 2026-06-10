<?php

declare(strict_types=1);

namespace Nam\CurrencyFormat\Plugin;

use Magento\Framework\Locale\Format;

class PriceFormatPlugin
{
    public function afterGetPriceFormat(Format $subject, array $result): array
    {
        if (($result['pattern'] ?? '') === '') {
            return $result;
        }

        if (str_contains($result['pattern'], '₫')) {
            $result['precision'] = 0;
            $result['requiredPrecision'] = 0;
            $result['integerRequired'] = true;
        }

        return $result;
    }
}
