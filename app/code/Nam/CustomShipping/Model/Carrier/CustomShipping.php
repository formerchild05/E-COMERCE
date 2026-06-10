<?php

declare(strict_types=1);

namespace Nam\CustomShipping\Model\Carrier;

use Magento\Framework\App\Config\ScopeConfigInterface;
use Magento\Quote\Model\Quote\Address\RateRequest;
use Magento\Quote\Model\Quote\Address\RateResult\ErrorFactory;
use Magento\Quote\Model\Quote\Address\RateResult\MethodFactory;
use Magento\Shipping\Model\Carrier\AbstractCarrier;
use Magento\Shipping\Model\Carrier\CarrierInterface;
use Magento\Shipping\Model\Rate\Result;
use Magento\Shipping\Model\Rate\ResultFactory;
use Psr\Log\LoggerInterface;

class CustomShipping extends AbstractCarrier implements CarrierInterface
{
    protected $_code = 'nam_shipping';

    protected $_isFixed = true;

    private const METHODS = [
        'express' => [
            'title' => 'Giao hàng nhanh',
            'description' => 'Giao hàng nhanh trong 1-3 ngày',
            'price_config' => 'express_price',
        ],
        'urgent' => [
            'title' => 'Giao hàng hỏa tốc',
            'description' => 'Giao hàng nhanh trong 1-2 ngày, muộn nhất là ngày mai',
            'price_config' => 'urgent_price',
        ],
        'standard' => [
            'title' => 'Giao hàng bình thường',
            'description' => 'Giao hàng trong 4-5 ngày',
            'price_config' => 'standard_price',
        ],
    ];

    public function __construct(
        ScopeConfigInterface $scopeConfig,
        ErrorFactory $rateErrorFactory,
        LoggerInterface $logger,
        private readonly ResultFactory $rateResultFactory,
        private readonly MethodFactory $rateMethodFactory,
        array $data = []
    ) {
        parent::__construct($scopeConfig, $rateErrorFactory, $logger, $data);
    }

    public function collectRates(RateRequest $request)
    {
        if (!$this->getConfigFlag('active')) {
            return false;
        }

        /** @var Result $result */
        $result = $this->rateResultFactory->create();

        foreach (self::METHODS as $code => $methodConfig) {
            $price = (float) $this->getConfigData($methodConfig['price_config']);
            $method = $this->rateMethodFactory->create();
            $method->setCarrier($this->_code);
            $method->setCarrierTitle($this->getConfigData('title'));
            $method->setMethod($code);
            $method->setMethodTitle(
                $methodConfig['title'] . ' - ' . $methodConfig['description']
            );
            $method->setMethodDescription($methodConfig['description']);
            $method->setPrice($price);
            $method->setCost($price);
            $result->append($method);
        }

        return $result;
    }

    public function getAllowedMethods(): array
    {
        $methods = [];

        foreach (self::METHODS as $code => $methodConfig) {
            $methods[$code] = $methodConfig['title'];
        }

        return $methods;
    }
}
