define([], function () {
    'use strict';

    return function (config, element) {
        var grid = element.querySelector('.news-widget__grid');
        var pagination = element.querySelector('.news-widget__pagination');
        var pageNumbers = element.querySelector('.news-widget__page-numbers');
        var pageInfo = element.querySelector('.news-widget__page-info');
        var previousButton = element.querySelector('.news-widget__page-prev');
        var nextButton = element.querySelector('.news-widget__page-next');

        if (!grid || !pagination || !pageNumbers || !pageInfo ||
            !previousButton || !nextButton) {
            return;
        }

        var pageSize = 6;
        var currentPage = 1;
        var cards = Array.prototype.slice.call(
            grid.querySelectorAll('.news-widget__card')
        );
        var totalPages = Math.ceil(cards.length / pageSize);

        function renderPagination() {
            pageNumbers.innerHTML = '';
            pagination.hidden = totalPages <= 1;

            if (totalPages <= 1) {
                return;
            }

            previousButton.disabled = currentPage === 1;
            nextButton.disabled = currentPage === totalPages;
            pageInfo.textContent = 'Trang ' + currentPage + '/' + totalPages +
                ' · ' + cards.length + ' bài viết';

            for (var page = 1; page <= totalPages; page += 1) {
                var button = document.createElement('button');

                button.type = 'button';
                button.className = 'news-widget__page-number';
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

        function renderPage(scrollToGrid) {
            var start = (currentPage - 1) * pageSize;
            var end = start + pageSize;

            cards.forEach(function (card, index) {
                card.hidden = index < start || index >= end;
            });

            renderPagination();

            if (scrollToGrid) {
                grid.scrollIntoView({behavior: 'smooth', block: 'start'});
            }
        }

        pageNumbers.addEventListener('click', function (event) {
            var button = event.target.closest('[data-page]');

            if (!button) {
                return;
            }

            currentPage = Number(button.dataset.page);
            renderPage(true);
        });

        previousButton.addEventListener('click', function () {
            if (currentPage > 1) {
                currentPage -= 1;
                renderPage(true);
            }
        });

        nextButton.addEventListener('click', function () {
            if (currentPage < totalPages) {
                currentPage += 1;
                renderPage(true);
            }
        });

        renderPage(false);
    };
});
