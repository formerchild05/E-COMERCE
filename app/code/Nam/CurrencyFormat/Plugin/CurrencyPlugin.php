<?php

declare(strict_types=1);

namespace Nam\CurrencyFormat\Plugin;

use Magento\Directory\Model\Currency;

class CurrencyPlugin
{
    private const CURRENCY_CODE = 'VND';

    public function beforeFormatPrecision(
        Currency $subject,
        $price,
        $precision,
        $options = [],
        $includeContainer = true,
        $addBrackets = false
    ): array {
        if ($subject->getCode() === self::CURRENCY_CODE) {
            $precision = 0;
            $options['precision'] = 0;
        }

        return [$price, $precision, $options, $includeContainer, $addBrackets];
    }
}
