<?php

namespace Tam\Exchange\Block;

use Magento\Framework\View\Element\Template;
use Tam\Exchange\Model\ExchangeService;

class Exchange extends Template
{
    private ExchangeService $exchangeService;

    public function __construct(
        Template\Context $context,
        ExchangeService $exchangeService,
        array $data = []
    ) {
        $this->exchangeService = $exchangeService;
        parent::__construct($context, $data);
    }

    public function getExchangeData(): array
    {
        return $this->exchangeService->getRates();
    }

    public function formatRate(string $rate): string
    {
        $rate = trim($rate);

        if ($rate === '' || $rate === '-') {
            return 'Chưa có';
        }

        return preg_replace('/\.00$/', '', $rate) ?? $rate;
    }

    public function getRateValue(string $rate): float
    {
        $normalizedRate = str_replace(',', '', trim($rate));

        return is_numeric($normalizedRate) ? (float) $normalizedRate : PHP_FLOAT_MAX;
    }
}
