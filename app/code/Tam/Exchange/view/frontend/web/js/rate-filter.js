define([], function () {
    'use strict';

    function normalize(value) {
        return String(value || '')
            .normalize('NFD')
            .replace(/[\u0300-\u036f]/g, '')
            .replace(/đ/g, 'd')
            .toLowerCase()
            .trim();
    }

    return function (config, element) {
        var searchInput = element.querySelector('.exchange-widget__search-input');
        var sortSelect = element.querySelector('.exchange-widget__sort-select');
        var list = element.querySelector('.exchange-widget__rate-list');
        var noResults = element.querySelector('.exchange-widget__no-results');
        var pagination = element.querySelector('.exchange-widget__pagination');
        var pageNumbers = element.querySelector('.exchange-widget__page-numbers');
        var pageInfo = element.querySelector('.exchange-widget__page-info');
        var previousButton = element.querySelector('.exchange-widget__page-prev');
        var nextButton = element.querySelector('.exchange-widget__page-next');

        if (!searchInput || !sortSelect || !list || !noResults || !pagination ||
            !pageNumbers || !pageInfo || !previousButton || !nextButton) {
            return;
        }

        var pageSize = 6;
        var currentPage = 1;
        var cards = Array.prototype.slice.call(
            list.querySelectorAll('.exchange-widget__rate-card')
        );

        function compareCards(first, second) {
            var sortValue = sortSelect.value;

            if (sortValue === 'transfer-asc' || sortValue === 'transfer-desc') {
                var firstRate = Number(first.dataset.transfer);
                var secondRate = Number(second.dataset.transfer);
                var direction = sortValue === 'transfer-asc' ? 1 : -1;
                var missingRate = Number.MAX_VALUE / 2;

                if (firstRate >= missingRate && secondRate < missingRate) {
                    return 1;
                }

                if (secondRate >= missingRate && firstRate < missingRate) {
                    return -1;
                }

                return (firstRate - secondRate) * direction;
            }

            if (sortValue === 'name-asc') {
                return first.dataset.name.localeCompare(second.dataset.name, 'vi');
            }

            return Number(first.dataset.index) - Number(second.dataset.index);
        }

        function renderPagination(totalItems) {
            var totalPages = Math.ceil(totalItems / pageSize);

            pageNumbers.innerHTML = '';
            pagination.hidden = totalPages <= 1;

            if (totalPages === 0) {
                return;
            }

            previousButton.disabled = currentPage === 1;
            nextButton.disabled = currentPage === totalPages;
            pageInfo.textContent = 'Trang ' + currentPage + '/' + totalPages +
                ' · ' + totalItems + ' ngoại tệ';

            for (var page = 1; page <= totalPages; page += 1) {
                var button = document.createElement('button');

                button.type = 'button';
                button.className = 'exchange-widget__page-number';
                button.textContent = page;
                button.dataset.page = page;
                button.setAttribute('aria-label', 'Trang ' + page);

                if (page === currentPage) {
                    button.classList.add('is-active');
                    button.setAttribute('aria-current', 'page');
                }

                pageNumbers.appendChild(button);
            }
        }

        function updateRates(resetPage) {
            var query = normalize(searchInput.value);
            var sortedCards = cards.slice().sort(compareCards);
            var filteredCards = sortedCards.filter(function (card) {
                var searchableValue = normalize(
                    card.dataset.code + ' ' + card.dataset.name
                );

                return searchableValue.indexOf(query) !== -1;
            });
            var totalPages = Math.ceil(filteredCards.length / pageSize);

            if (resetPage) {
                currentPage = 1;
            }

            currentPage = Math.max(1, Math.min(currentPage, totalPages || 1));

            sortedCards.forEach(function (card) {
                card.hidden = true;
                list.appendChild(card);
            });

            filteredCards
                .slice((currentPage - 1) * pageSize, currentPage * pageSize)
                .forEach(function (card) {
                    card.hidden = false;
                });

            list.hidden = filteredCards.length === 0;
            noResults.hidden = filteredCards.length !== 0;
            renderPagination(filteredCards.length);
        }

        searchInput.addEventListener('input', function () {
            updateRates(true);
        });

        sortSelect.addEventListener('change', function () {
            updateRates(true);
        });

        pageNumbers.addEventListener('click', function (event) {
            var button = event.target.closest('[data-page]');

            if (!button) {
                return;
            }

            currentPage = Number(button.dataset.page);
            updateRates(false);
            list.scrollIntoView({behavior: 'smooth', block: 'start'});
        });

        previousButton.addEventListener('click', function () {
            if (currentPage > 1) {
                currentPage -= 1;
                updateRates(false);
                list.scrollIntoView({behavior: 'smooth', block: 'start'});
            }
        });

        nextButton.addEventListener('click', function () {
            var visibleCards = cards.filter(function (card) {
                var query = normalize(searchInput.value);
                var searchableValue = normalize(
                    card.dataset.code + ' ' + card.dataset.name
                );

                return searchableValue.indexOf(query) !== -1;
            });
            var totalPages = Math.ceil(visibleCards.length / pageSize);

            if (currentPage < totalPages) {
                currentPage += 1;
                updateRates(false);
                list.scrollIntoView({behavior: 'smooth', block: 'start'});
            }
        });

        updateRates(true);
    };
});
