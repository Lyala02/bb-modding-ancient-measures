/* ES5 view only. Tallies, prices and delivery are authoritative in Squirrel. */
var OldExchangeScreen = function () {
    MSUUIScreen.call(this);
    this.mID = 'OldExchangeScreen';
    this.mData = null;
    this.mLauncher = null;
    this.mConfirm = null;
    this.mCanCommit = false;
    this.mConfirmFocus = null;
    this.mBusy = false;
    this.mLast = '';
    this.mTab = 'trade';
    this.mGoodsPage = 0;
};
OldExchangeScreen.prototype = Object.create(MSUUIScreen.prototype);
OldExchangeScreen.prototype.constructor = OldExchangeScreen;

OldExchangeScreen.prototype.createDIV = function (parent) {
    var self = this;
    this.mLauncher = $('<button type="button" class="oe-plate oe-launcher"></button>').hide().appendTo(parent);
    var launcherContent = $('<span class="oe-launcher-content"></span>').appendTo(this.mLauncher);
    this.mLauncherIcon = $('<img class="oe-symbol" alt=""/>').appendTo(launcherContent);
    this.mLauncherLabel = $('<span class="oe-plate-label"></span>').appendTo(launcherContent);
    this.mLauncher.on('click.oe', function () { self.call('onOpenPressed'); });
    this.mLauncher.on('mousedown.oe', function () { $(this).addClass('oe-pointer-focus'); });
    this.mLauncher.on('blur.oe keydown.oe', function () { $(this).removeClass('oe-pointer-focus'); });
    this.mContainer = $('<div class="oe-screen" role="dialog" aria-modal="true" aria-labelledby="oe-title" tabindex="-1"></div>').hide().appendTo(parent);
    var panel = $('<div class="oe-panel"></div>').appendTo(this.mContainer); this.mPanel = panel;
    var head = $('<div class="oe-head"></div>').appendTo(panel);
    $('<div><h1 id="oe-title">Old Exchange</h1></div>').appendTo(head);
    this.plate('Leave', 'oe-plate-short oe-close').attr('aria-label', 'Leave the Exchange').appendTo(head).on('click.oe', function () { self.call('onClosePressed'); });
    var bodyHost = $('<div class="oe-scroll-host oe-body-host"></div>').appendTo(panel);
    this.mBodyList = this.nativeList(bodyHost, 'oe-body-native-list');
    this.mBody = this.mBodyList.aciScrollBar('container');
    var body = $('<div class="oe-body"></div>').appendTo(this.mBodyList.findListScrollContainer());
    var aside = $('<div class="oe-aside"></div>').appendTo(body);
    this.mBroker = $('<img class="oe-broker" alt="An Old Exchange contact">').appendTo(aside);
    this.mBrokerName = $('<h2 class="oe-broker-name"></h2>').appendTo(aside);
    this.mBalance = $('<div class="oe-balance"><img src="coui://gfx/ui/old_exchange/oe_tally_64.png" alt=""><span></span><small class="oe-balance-label">Tallies</small></div>').appendTo(aside);
    this.mMeeting = $('<p class="oe-meeting"></p>').appendTo(aside);
    this.mNotice = $('<p class="oe-notice"></p>').appendTo(aside);
    var main = $('<div class="oe-main"></div>').appendTo(body);
    var tabs = $('<div class="oe-tabs" role="tablist" aria-label="Exchange views"></div>').appendTo(main);
    this.mGoodsButton = this.plate('Goods', 'oe-plate-short').attr({role:'tab', id:'oe-goods-tab', 'aria-controls':'oe-goods'}).hide().appendTo(tabs).on('click.oe', function () { self.selectTab('goods'); });
    this.mTradeButton = this.plate('Work', 'oe-plate-short').attr({role:'tab', id:'oe-trade-tab', 'aria-controls':'oe-trade'}).appendTo(tabs).on('click.oe', function () { self.selectTab('trade'); });
    this.mAccountButton = this.plate('Ledger', 'oe-plate-short').attr({role:'tab', id:'oe-account-tab', 'aria-controls':'oe-account'}).appendTo(tabs).on('click.oe', function () { self.selectTab('account'); });
    this.mGoods = $('<div id="oe-goods" role="tabpanel" aria-labelledby="oe-goods-tab"></div>').hide().appendTo(main);
    this.mGoodsOffers = $('<div class="oe-offers oe-goods-offers"></div>').appendTo(this.mGoods);
    var pages = $('<div class="oe-pages" aria-label="Goods pages"></div>').appendTo(this.mGoods);
    this.mPreviousGoods = this.plate('<', 'oe-plate-arrow').attr('aria-label', 'Previous goods').appendTo(pages).on('click.oe', function () { self.cancel(); self.mGoodsPage--; self.renderGoods(); });
    this.mGoodsPageLabel = $('<span role="status"></span>').appendTo(pages);
    this.mNextGoods = this.plate('>', 'oe-plate-arrow').attr('aria-label', 'Next goods').appendTo(pages).on('click.oe', function () { self.cancel(); self.mGoodsPage++; self.renderGoods(); });
    this.mTrade = $('<div id="oe-trade" role="tabpanel" aria-labelledby="oe-trade-tab"></div>').appendTo(main);
    this.mOffers = $('<div class="oe-offers"></div>').appendTo(this.mTrade);
    this.mWork = $('<div class="oe-work"></div>').appendTo(this.mTrade);
    this.mAccount = $('<div id="oe-account" class="oe-account" role="tabpanel" aria-labelledby="oe-account-tab"></div>').hide().appendTo(main);
    this.mStatus = $('<div class="oe-status" role="status" aria-live="polite"></div>').appendTo(panel);
    this.mConfirmation = $('<div class="oe-confirm-shade" role="alertdialog" aria-modal="true" aria-labelledby="oe-confirm-title"></div>').hide().appendTo(this.mContainer);
    this.mConfirmPanel = $('<div class="oe-confirm-panel"></div>').appendTo(this.mConfirmation);
    var confirmHost = $('<div class="oe-scroll-host oe-confirm-host"></div>').appendTo(this.mConfirmPanel);
    this.mConfirmList = this.nativeList(confirmHost, 'oe-confirm-native-list');
    this.mConfirmList.aciScrollBar('container').addClass('oe-confirm-box');
    var box = $('<div class="oe-confirm-content"><h2 id="oe-confirm-title" tabindex="-1">Honor this claim?</h2></div>').appendTo(this.mConfirmList.findListScrollContainer());
    this.mConfirmText = $('<p></p>').appendTo(box);
    this.mConfirmDetails = $('<p class="oe-native-details"></p>').appendTo(box);
    this.mRefit = $('<div class="oe-refit"></div>').hide().appendTo(box);
    this.mConfirmReason = $('<p class="oe-confirm-reason" role="status"></p>').appendTo(box);
    var actions = $('<div class="oe-confirm-actions"></div>').appendTo(this.mConfirmPanel);
    this.mConfirmActions = actions;
    this.mCancel = this.plate('Cancel', 'oe-plate-short').appendTo(actions).on('click.oe', function () { self.cancel(); });
    this.mCommit = this.plate('Buy', 'oe-plate-short oe-primary').appendTo(actions).on('click.oe', function () { self.commit(); });
    $(document).on('keydown.oldExchange', function (event) {
        if (!self.mIsVisible) return;
        if (self.scrollTooltip(event)) return;
        if (self.scrollConfirmation(event)) return;
        if (event.keyCode === 27) {
            event.preventDefault(); event.stopPropagation();
            if (self.mConfirm !== null) self.cancel(); else self.call('onClosePressed');
        } else if (event.keyCode === 9) {
            self.mContainer.removeClass('oe-pointer-focus');
            self.trapFocus(event);
        }
    });
    this.mTooltip = $('<div class="oe-tooltip" role="tooltip"></div>').hide().appendTo(this.mContainer);
    this.mContainer.on('mousedown.oe', 'button, .oe-offer, .oe-obligation, .oe-report, summary', function () { self.mContainer.addClass('oe-pointer-focus'); });
    this.mContainer.on('mouseenter.oe focusin.oe', '[data-oe-tip]', function () { self.showTip($(this)); });
    this.mContainer.on('mouseleave.oe focusout.oe', '[data-oe-tip]', function () { self.mTooltip.hide(); });
    $(window).on('resize.oldExchange', function () { self.mTooltip.hide(); self.layout(); });
};

OldExchangeScreen.prototype.plate = function (label, classes) {
    var button = $('<button type="button" class="oe-plate"><span class="oe-plate-label"></span></button>').addClass(classes);
    button.children('.oe-plate-label').text(label);
    return button;
};

OldExchangeScreen.prototype.layout = function () {
    if (!this.mIsVisible || !this.mPanel) return;
    var unit = parseFloat($(document.documentElement).css('font-size')) || 10;
    // Pixel width alone misses large native UI scales. Reserve enough room for readable offers.
    this.mContainer.toggleClass('oe-compact', this.mPanel[0].getBoundingClientRect().width < 78 * unit);
    this.mContainer.toggleClass('oe-short', window.innerHeight < 34 * unit);
    var padding = parseFloat(this.mPanel.css('padding-top')) + parseFloat(this.mPanel.css('padding-bottom'));
    var room = window.innerHeight * .94 - this.mPanel.find('.oe-head').outerHeight(true) - padding - this.mStatus.outerHeight(true) - unit;
    this.sizeNativeList(this.mBodyList, Math.max(80, room));
    if (this.mConfirm !== null && this.mConfirmation.is(':visible')) {
        var confirmPadding = parseFloat(this.mConfirmPanel.css('padding-top')) + parseFloat(this.mConfirmPanel.css('padding-bottom'));
        // Actions stay outside the native scrolling viewport. Measuring them
        // separately keeps Coherent's cached content height from clipping them.
        var actionHeight = this.mConfirmActions.outerHeight(true);
        var room = Math.max(20, window.innerHeight * .84 - confirmPadding - actionHeight);
        var content = this.mConfirmList.find('.oe-confirm-content');
        var readingTop = this.mConfirmList.aciScrollBar('container').scrollTop();
        // Measure from the full available viewport first. Otherwise an old
        // scrollbar can leave a narrow cached width and over-size short terms.
        content.parent().css('padding-right', '');
        this.mConfirmList.parent().height(room);
        this.mConfirmList.trigger('update', true);
        this.updateRefitLists();
        if (Math.max(content.outerHeight(true), content.parent().outerHeight(true)) > room) {
            content.parent().css('padding-right', 2.6 * unit);
            this.mConfirmList.trigger('update', true);
            this.updateRefitLists();
        }
        // The native scroll container also owns the final paragraph margin.
        // Include it so short terms do not grow a spurious scrollbar.
        var natural = Math.max(content.outerHeight(true), content.parent().outerHeight(true));
        var height = Math.min(room, Math.ceil(natural));
        this.mConfirmList.parent().height(height);
        this.mConfirmPanel.css('height', height + confirmPadding + actionHeight);
        this.mConfirmList.trigger('update', true);
        // Removing the gutter briefly shortens the account and clamps scrollTop.
        // Restore the reading position only after the final width is measured.
        if (readingTop > 0) this.mConfirmList.trigger('scroll', {top: readingTop});
    }
    this.updateNativeFrame(this.mPanel);
    if (this.mConfirmation.is(':visible')) this.updateNativeFrame(this.mConfirmPanel);
};

// Coherent supports these ordinary clipped images even where border-image is
// parsed without being painted. This changes only transient frame geometry.
OldExchangeScreen.prototype.updateNativeFrame = function (panel) {
    if (!panel || !panel.is(':visible')) return;
    var bounds = panel[0].getBoundingClientRect(), width = bounds.right - bounds.left, height = bounds.bottom - bounds.top;
    if (width <= 0 || height <= 0) return;
    var unit = parseFloat($(document.documentElement).css('font-size')) || 10;
    var compact = this.mContainer.hasClass('oe-compact'), cap = (compact ? 1.4 : 2.4) * unit;
    if (compact && this.mContainer.hasClass('oe-short') && panel[0] === this.mPanel[0]) cap = .8 * unit;
    cap = Math.min(cap, width / 2, height / 2);
    var frame = panel.children('.oe-frame');
    if (!frame.length) {
        frame = $('<div class="oe-frame" aria-hidden="true"></div>').appendTo(panel);
        for (var row = 0; row < 3; row++) for (var col = 0; col < 3; col++) {
            if (row === 1 && col === 1) continue;
            var piece = $('<div class="oe-frame-piece"></div>').attr('data-frame-row', row).attr('data-frame-col', col).appendTo(frame);
            $('<img class="oe-frame-art" alt="">').attr('src', 'coui://gfx/ui/skin/popup_background_600x300.png').appendTo(piece);
        }
    }
    frame.css({width: width, height: height});
    var sourceX = [0, 24, 576], sourceY = [0, 24, 276], sourceWidth = [24, 552, 24], sourceHeight = [24, 252, 24];
    var x = [0, cap, width - cap], y = [0, cap, height - cap], widths = [cap, width - cap * 2, cap], heights = [cap, height - cap * 2, cap];
    frame.children('.oe-frame-piece').each(function () {
        var piece = $(this), row = parseInt(piece.attr('data-frame-row'), 10), col = parseInt(piece.attr('data-frame-col'), 10);
        var scaleX = widths[col] / sourceWidth[col], scaleY = heights[row] / sourceHeight[row];
        piece.css({left: x[col], top: y[row], width: widths[col], height: heights[row]});
        piece.children('img').css({width: 600 * scaleX, height: 300 * scaleY, left: -sourceX[col] * scaleX, top: -sourceY[row] * scaleY});
    });
};

OldExchangeScreen.prototype.sizeNativeList = function (list, maximum) {
    if (!list) return;
    var content = list.findListScrollContainer(), unit = parseFloat($(document.documentElement).css('font-size')) || 10;
    content.css('padding-right', '');
    if (content.outerHeight(true) > maximum) content.css('padding-right', 2.6 * unit);
    list.parent().height(Math.min(maximum, Math.max(1, content.outerHeight(true))));
    list.trigger('update', true);
};
OldExchangeScreen.prototype.destroyNativeList = function (list) {
    if (!list || !list.hasClass('aciScrollBar')) return;
    list.off('.oe-scroll'); list.aciScrollBar('vertical').off('.oe-scroll'); list.destroyList();
};
OldExchangeScreen.prototype.nativeList = function (host, cls) {
    var list = host.createList(14, cls, true);
    // Keep native track/thumb behavior and normalize wheel notches in both engines.
    list.add(list.aciScrollBar('vertical')).off('mousewheel.aciScrollBar').on('mousewheel.oe-scroll', function (event, delta) {
        var movement, viewport = list.aciScrollBar('container');
        if (delta && typeof delta === 'object') movement = -delta.delta * list.aciScrollBar('options').delta;
        else {
            var input = event.originalEvent || event;
            if (typeof delta !== 'number') delta = input.wheelDelta || -input.detail || 0;
            movement = -Math.max(-1, Math.min(1, delta)) * (parseFloat(host.css('font-size')) || 14) * 2;
        }
        if (isFinite(movement) && movement !== 0) list.trigger('scroll', {top: Math.max(0, viewport.scrollTop() + movement)});
        event.preventDefault(); event.stopPropagation(); return false;
    });
    return list;
};

OldExchangeScreen.prototype.destroyRefitLists = function () {
    if (!this.mRefit) return;
    var self = this;
    this.mRefit.find('.oe-refit-native-list').each(function () { self.destroyNativeList($(this)); });
};
OldExchangeScreen.prototype.updateRefitLists = function () {
    if (!this.mRefit || !this.mRefit.is(':visible')) return;
    var self = this, unit = parseFloat($(document.documentElement).css('font-size')) || 10;
    this.mRefit.find('.oe-refit-native-list').each(function () {
        var list = $(this);
        // The parent confirmation viewport has just changed width. Refresh the
        // nested native viewport before measuring wrapped armor names.
        list.trigger('update', true);
        self.sizeNativeList(list, 22 * unit);
    });
};
OldExchangeScreen.prototype.refitList = function (parent, group) {
    var host = $('<div class="oe-refit-list-host"></div>').appendTo(parent);
    var list = this.nativeList(host, 'oe-refit-native-list');
    list.aciScrollBar('container').addClass('oe-refit-list').attr('data-refit-list', group.role).attr('role', 'group').attr('aria-label', group.title);
    return list.findListScrollContainer();
};

OldExchangeScreen.prototype.call = function (method, data) {
    if (this.mSQHandle !== null) SQ.call(this.mSQHandle, method, data === undefined ? null : data);
};
OldExchangeScreen.prototype.request = function () {
    return {Epoch: this.mData.Epoch, Visit: this.mData.Visit, Revision: this.mData.Revision};
};
OldExchangeScreen.prototype.selectTab = function (tab) {
    if (!this.mData || ((tab === 'trade' || tab === 'goods') && !this.mData.Trade)) tab = 'account';
    this.cancel(); this.mTab = tab; this.mStatus.text(''); if (this.mBody) this.mBody.scrollTop(0);
    this.mTrade.toggle(tab === 'trade'); this.mAccount.toggle(tab === 'account');
    this.mGoods.toggle(tab === 'goods');
    this.mGoodsButton.attr('aria-selected', tab === 'goods' ? 'true' : 'false');
    this.mTradeButton.attr('aria-selected', tab === 'trade' ? 'true' : 'false');
    this.mAccountButton.attr('aria-selected', tab === 'account' ? 'true' : 'false');
    this.layout();
};
OldExchangeScreen.prototype.findOffer = function (request) {
    var rows = request.Channel === 'goods' ? this.mData.Goods : request.Channel === 'order' ? this.mData.Orders : this.mData.Offers;
    var found = null;
    $.each(rows || [], function (i, row) { if (row.Index === request.Index) found = row; });
    return found;
};
/* Native UI keeps explanation on hover. Literal text is never interpreted as markup. */
OldExchangeScreen.prototype.tip = function (node, text) {
    var self = this;
    // Bind on the owner before an enclosing native list consumes wheel events.
    return node.attr('data-oe-tip', text || '').attr('title', null).off('mousewheel.oe-tip').on('mousewheel.oe-tip', function (event, delta) {
        var tip = self.mTooltip;
        if (!tip || !tip.is(':visible') || tip.data('owner') !== this || tip[0].scrollHeight <= tip[0].clientHeight + 1) return;
        var input = event.originalEvent || event;
        var amount = delta && typeof delta === 'object' ? -delta.delta * 40 : -Math.max(-1, Math.min(1, delta || input.wheelDelta || -input.detail || -input.deltaY || 0)) * 40;
        tip.scrollTop(tip.scrollTop() + amount);
        event.preventDefault(); event.stopPropagation();
    });
};
OldExchangeScreen.prototype.showTip = function (node) {
    var text = node.attr('data-oe-tip');
    if (!text || !this.mIsVisible || (this.mConfirm !== null && !node.closest('.oe-confirm-shade').length)) return;
    this.mTooltip.data('owner',node[0]).text(text).show().scrollTop(0);
    var bounds = node[0].getBoundingClientRect(), width = this.mTooltip.outerWidth(), height = this.mTooltip.outerHeight();
    this.mTooltip.css({left:Math.max(8, Math.min(window.innerWidth - width - 8, bounds.left)), top:Math.max(8, Math.min(window.innerHeight - height - 8, bounds.bottom + 6))});
};
// Only overflowing, focused help consumes reading keys. Escape/Tab retain native flows.
OldExchangeScreen.prototype.scrollTooltip = function (event) {
    var tip = this.mTooltip, key = event.keyCode;
    if (!tip || !tip.is(':visible') || event.ctrlKey || event.altKey || event.metaKey || tip.data('owner') !== document.activeElement ||
        [33,34,35,36].indexOf(key) < 0 || tip[0].scrollHeight <= tip[0].clientHeight + 1) return false;
    var height = tip[0].clientHeight, top = tip.scrollTop();
    tip.scrollTop(key === 35 ? tip[0].scrollHeight : key === 36 ? 0 : top + (key === 34 ? height : -height));
    event.preventDefault(); event.stopPropagation(); return true;
};
// Reading keys belong to the focused confirmation and its existing native list.
OldExchangeScreen.prototype.scrollConfirmation = function (event) {
    var key = event.keyCode, area = this.mConfirmation;
    if (this.mConfirm === null || !area || !area.is(':visible') || event.ctrlKey || event.altKey || event.metaKey || event.shiftKey ||
        [33,34,35,36].indexOf(key) < 0 || !$.contains(area[0], document.activeElement)) return false;
    // A refit selector retains its own navigation; do not scroll its ancestor.
    if ($(document.activeElement).closest('.oe-refit-native-list').length) return false;
    var viewport = this.mConfirmList.aciScrollBar('container'), height = viewport[0].clientHeight;
    if (viewport[0].scrollHeight <= height + 1) return false;
    var top = key === 35 ? viewport[0].scrollHeight : key === 36 ? 0 : viewport.scrollTop() + (key === 34 ? height : -height);
    this.mConfirmList.trigger('scroll', {top: Math.max(0, top)});
    event.preventDefault(); event.stopPropagation(); return true;
};
OldExchangeScreen.prototype.icon = function (path, parent, cls) {
    return $('<img alt="">').addClass(cls || 'oe-symbol').attr('src', 'coui://gfx/' + path).appendTo(parent);
};
OldExchangeScreen.prototype.price = function (amount, parent, reward) {
    var node = $('<span class="oe-price"></span>').appendTo(parent);
    $('<span></span>').addClass(reward ? 'oe-reward-label' : 'oe-cost-label').text(reward ? 'Reward:' : 'Cost:').appendTo(node);
    this.icon('ui/old_exchange/oe_tally_64.png', node);
    $('<span></span>').text(amount + (amount === 1 ? ' Tally' : ' Tallies')).appendTo(node);
    var meaning = (reward ? 'Reward: ' : 'Cost: ') + amount + (amount === 1 ? ' Tally' : ' Tallies');
    if (!reward && amount === 0) meaning += '. Reserved claim; no Tallies due.';
    return this.tip(node.attr('aria-label', meaning), meaning);
};
OldExchangeScreen.prototype.offer = function (offer, parent, stock) {
    var self = this, row = $('<div class="oe-offer" role="button" tabindex="0"></div>').toggleClass('oe-sold', offer.Status === 'sold').appendTo(parent);
    row.attr('aria-label', 'Inspect ' + offer.Name).attr('aria-disabled', !offer.CanInspect || this.mBusy ? 'true' : 'false');
    if (stock) row.attr('data-stock-channel', offer.Channel).attr('data-stock-row', offer.Index);
    else row.attr('data-offer', offer.Index);
    if (offer.Icon) this.icon(offer.Icon, row, 'oe-item');
    var copy = $('<div class="oe-offer-copy"></div>').appendTo(row);
    $('<h3></h3>').text(offer.Name).appendTo(copy);
    this.price(offer.Price, row);
    this.tip(row, [offer.Details || offer.Text, offer.Reason].filter(function (v) { return !!v; }).join('\n'));
    row.on('click.oe', function () { self.confirm(offer); }).on('keydown.oe', function (e) { if (e.which === 13 || e.which === 32) { e.preventDefault(); self.confirm(offer); } });
    if (offer.Reason) {
        var warning = $('<span class="oe-reason"></span>').appendTo(copy);
        this.icon('ui/icons/' + (offer.Status === 'sold' ? 'papers.png' : 'warning.png'), warning);
    }
    return row;
};
OldExchangeScreen.prototype.renderGoods = function () {
    var self = this, data = this.mData;
    if (!data) return;
    var rows = (data.Orders || []).concat(data.Goods || []).filter(function (row) { return row.Status !== 'sold'; }), pageCount = Math.max(1, Math.ceil(rows.length / 6));
    this.mGoodsPage = Math.max(0, Math.min(this.mGoodsPage, pageCount - 1));
    this.mGoodsOffers.empty();
    $.each(rows.slice(this.mGoodsPage * 6, this.mGoodsPage * 6 + 6), function (i, offer) { self.offer(offer, self.mGoodsOffers, true); });
    if (!rows.length) $('<p class="oe-empty"></p>').text('Empty table').appendTo(this.mGoodsOffers);
    this.mGoodsPageLabel.text((this.mGoodsPage + 1) + ' / ' + pageCount);
    this.mPreviousGoods.prop('disabled', this.mGoodsPage === 0 || this.mBusy);
    this.mNextGoods.prop('disabled', this.mGoodsPage + 1 >= pageCount || this.mBusy);
    this.mPreviousGoods.parent().toggle(pageCount > 1);
    this.layout();
};
OldExchangeScreen.prototype.jobSummary = function (data) {
    var jobLabels = {active:'In progress', won:'Completed', failed:'Failed', expired:'Expired', abandoned:'Abandoned', spawning:'Preparing', blocked:'Needs review', none:'No work'};
    var activeTerms = data.JobKind === 'verification' ? (data.JobStage === 'return' ? 'Seen occupied on day ' + data.JobProofDay + '. Return to ' + data.JobReturnTown : 'Scout ' + data.JobTargetName + ', ' + data.JobPlace + '. Confirm that it is occupied, then return to ' + data.JobReturnTown) : (data.JobKind === 'dispatch' ? 'Enter ' + data.JobPlace : 'Defeat the marked brigand escort ' + data.JobPlace + '. The stolen papers are recovered automatically');
    var acceptedTerms = data.JobKind === 'collection' ? data.JobTerms : activeTerms + ' before day ' + data.JobDeadline + '. ' + data.JobReward + (data.JobReward === 1 ? ' Tally.' : ' Tallies.');
    var jobText = data.JobName + '. ' + (jobLabels[data.JobStatus] || 'Unavailable') + '. ' + (data.JobStatus === 'active' ? acceptedTerms : (data.JobResult || ''));
    if ((data.JobKind === 'recovery' || data.JobKind === 'dispatch' || data.JobKind === 'collection') && /^(failed|expired|abandoned)$/.test(data.JobStatus) && jobText.indexOf('No Tallies were paid.') < 0) jobText += ' No Tallies were paid.';
    return {jobLabels: jobLabels, acceptedTerms: acceptedTerms, jobText: jobText};
};
OldExchangeScreen.prototype.renderGoodsSection = function (data) {
    var self = this;
    this.mOffers.empty();
    $.each(data.Offers, function (i, offer) {
        if (offer.Status === 'sold' || (data.Goods !== undefined && offer.Kind === 'item')) return;
        self.offer(offer, self.mOffers, false);
    });
    this.mGoodsButton.toggle(data.Goods !== undefined).prop('disabled', !data.Trade);
    this.renderGoods();
};
OldExchangeScreen.prototype.renderWork = function (data, conversationOpen, copy) {
    var self = this, nextAction = null;
    this.mWork.empty();
    if (data.Thread && data.Thread.Title) {
        var talk = $('<details class="oe-thread"></details>').prop('open', conversationOpen).appendTo(this.mWork);
        talk.on('toggle.oe', function () { self.conversationLayout(); });
        talk.on('click.oe', 'summary', function (e) { e.preventDefault(); talk.prop('open', !talk.prop('open')); self.conversationLayout(); });
        $('<summary tabindex="0"></summary>').text(data.Thread.Title).appendTo(talk);
        $('<p></p>').text(data.Thread.Prompt).appendTo(talk);
        if (!data.Thread.Closed && data.Thread.Options) $.each(data.Thread.Options, function (i, option) {
            self.plate(option.Label, 'oe-thread-choice').attr('data-choice', option.ID).prop('disabled', self.mBusy || !data.Trade || data.Thread.CanAdvance !== true).appendTo(talk).on('click.oe', function () {
                var request = self.request(); request.Choice = option.ID; self.mBusy = true; self.call('onAcknowledgeThread', request);
            });
        });
        if (!data.Thread.Closed && data.Thread.CanAdvance === false && data.Trade && !data.Blocked)
            $('<p class="oe-thread-wait" role="status">Continue this conversation when this broker next visits.</p>').appendTo(talk);
    }
    if (data.JobStatus === 'active') {
        var current = $('<div class="oe-active-job oe-job"></div>').appendTo(this.mWork);
        self.icon('ui/icons/contract_scroll.png', current, 'oe-job-icon');
        self.tip($('<h3></h3>').text(data.JobName).appendTo(current), copy.acceptedTerms);
        var destination = data.JobKind === 'collection' ? (data.CollectStage === 'carried' ? data.JobReturnTown : data.CollectTownName) : data.JobKind === 'verification' ? (data.JobStage === 'return' ? data.JobReturnTown : data.JobTargetName) : data.JobPlace;
        nextAction = data.JobKind === 'collection' ? (data.CollectStage === 'carried' ? 'Return to ' + destination : data.CollectPlan === 'onward' ? 'Go to ' + destination : 'Collect in ' + destination) : destination;
        $('<p class="oe-route"></p>').text(nextAction).appendTo(current);
        self.tip($('<span class="oe-deadline"></span>').text('Before day ' + data.JobDeadline).appendTo(current), copy.acceptedTerms);
        self.price(data.JobReward, current, true);
        self.tip(self.plate('Abandon', 'oe-plate-short oe-abandon').appendTo(current).prop('disabled', this.mBusy || !data.Trade), 'Abandon this job without payment. You cannot take another job during this visit.').on('click.oe', function () { self.mBusy = true; self.call('onAbandonJob', self.request()); });
    } else {
        $.each(data.Jobs, function (i, job) {
            if (!job.Available) return;
            var card = $('<div class="oe-job"></div>').appendTo(self.mWork);
            self.icon('ui/icons/' + (job.Kind === 'recovery' ? 'icon_contract_swords.png' : job.Kind === 'verification' ? 'vision.png' : job.Kind === 'collection' ? 'bag.png' : 'papers.png'), card, 'oe-job-icon');
            self.tip($('<h3></h3>').text(job.Name).appendTo(card), job.Terms.split('\n\n')[0]);
            if (job.Plans) $.each(job.Plans, function (n, plan) {
                var row = $('<div class="oe-job-action"></div>').appendTo(card);
                var action = self.plate(plan.ID === 'carry' ? 'Carry back' : 'Send onward', 'oe-accept').attr('data-job', job.Kind).attr('data-plan', plan.ID).appendTo(row).prop('disabled', !job.Available || self.mBusy);
                self.price(plan.Reward, row, true); self.tip(action, plan.Terms.split('\n\n').pop());
                action.on('click.oe', function () { var chosen = $.extend({}, job); chosen.Plan = plan.ID; chosen.Reward = plan.Reward; chosen.Terms = plan.Terms; chosen.PlanName = plan.ID === 'carry' ? 'Bring it back yourself' : 'Send it onward'; self.confirmJob(chosen); });
            });
            else {
                var row = $('<div class="oe-job-action"></div>').appendTo(card);
                var action = self.plate('Review', 'oe-plate-short oe-accept').attr('data-job', job.Kind).appendTo(row).prop('disabled', !job.Available || self.mBusy).on('click.oe', function () { self.confirmJob(job); });
                self.price(job.Reward, row, true); self.tip(action, 'Review the terms before accepting.');
            }
        });
    }
    if (data.JobStatus !== 'active' && !data.JobAvailable) self.tip($('<p class="oe-empty"></p>').text(data.JobStatus === 'none' ? 'No work' : copy.jobLabels[data.JobStatus]).appendTo(this.mWork), copy.jobText);
    return nextAction;
};
OldExchangeScreen.prototype.renderLedger = function (data, claimsOpen, copy, nextAction) {
    var self = this;
    this.mAccount.empty();
    if (data.JobStatus !== 'none') {
        var obligation = $('<div class="oe-obligation" tabindex="0"></div>').appendTo(this.mAccount);
        self.icon('ui/icons/contract_scroll.png', obligation);
        $('<strong></strong>').text(data.JobName).appendTo(obligation);
        $('<span></span>').text(copy.jobLabels[data.JobStatus] || 'Unavailable').appendTo(obligation);
        if (data.JobStatus === 'active') { $('<p class="oe-ledger-route"></p>').text(nextAction + '. Before day ' + data.JobDeadline).appendTo(obligation); }
        self.tip(obligation, copy.jobText);
    }
    var claims = $('<details class="oe-claims"><summary>Claims</summary></details>').prop('open', claimsOpen).appendTo(this.mAccount);
    claims.toggle(data.Receipts.length > 0);
    claims.on('toggle.oe', function () { self.layout(); });
    var table = $('<table class="oe-receipts"><thead><tr><th scope="col">Day</th><th scope="col">Claim</th><th scope="col"></th></tr></thead><tbody></tbody></table>').appendTo(claims);
    $.each(data.Receipts, function (i, receipt) {
        var tr = $('<tr></tr>').appendTo(table.find('tbody'));
        $('<td></td>').text(receipt.Day).appendTo(tr); self.tip($('<td></td>').text(receipt.Reason).appendTo(tr), receipt.Reason);
        $('<td></td>').text((receipt.Incoming ? '+' : '-') + receipt.Amount).appendTo(tr);
    });
    var reports = $('<section class="oe-reports"></section>').appendTo(this.mAccount);
    $.each(data.Reports, function (i, report) {
        var card = $('<article class="oe-report" tabindex="0"></article>').appendTo(reports);
        self.icon('ui/icons/' + (report.Kind === 'cache' ? 'bag.png' : 'camp.png'), card, 'oe-job-icon');
        $('<span class="oe-report-kind"></span>').text(report.Kind === 'cache' ? ({armor:'Named armor',weapon:'Named weapon',shield:'Named shield'}[report.Category] || 'Named item') : 'Camp report').appendTo(card);
        $('<h4></h4>').text(report.Name).appendTo(card);
        $('<p></p>').text(report.Place).appendTo(card);
        $('<span class="oe-report-date"></span>').text('Day ' + report.Day).appendTo(card);
        self.tip(card, (report.Kind === 'cache' ? 'Named ' + (report.Category === 'armor' ? 'body armor' : report.Category) + ' seen on day ' + report.Day + '. Quality unknown. ' : 'Camp reported on day ' + report.Day + '. ') + 'Later events may change the camp. Loot and safe passage are not promised.');
    });
    if (!data.Reports.length && data.JobStatus === 'none') $('<p class="oe-empty"></p>').text(data.Receipts.length ? 'No reports' : 'No entries').appendTo(reports);
};
OldExchangeScreen.prototype.render = function (data) {
    var self = this;
    var focused = $(document.activeElement), focusOffer = focused.attr('data-offer');
    var sameVisit = this.mData && data.Epoch === this.mData.Epoch && data.Visit === this.mData.Visit;
    var focusStockChannel = focused.attr('data-stock-channel'), focusStockRow = focused.attr('data-stock-row');
    var claimsOpen = sameVisit && this.mAccount.find('.oe-claims').prop('open') === true;
    var focusClaims = focused.is('.oe-claims summary');
    var sameConversation = this.mData && data.Thread && this.mData.Thread && data.Epoch === this.mData.Epoch && data.Visit === this.mData.Visit && data.Thread.Broker === this.mData.Thread.Broker;
    var conversationOpen = sameConversation && this.mWork.find('.oe-thread').prop('open') === true;
    var focusConversation = focused.closest('.oe-thread').length > 0, focusChoice = focused.attr('data-choice');
    var focusKind = focused.attr('data-job'), focusPlan = focused.attr('data-plan');
    var focusWork = focused.hasClass('oe-accept') ? '.oe-accept[data-job="' + focusKind + '"]' : focused.hasClass('oe-abandon') ? '.oe-abandon' : null;
    if (this.mConfirm !== null && (!data.Available || !data.Trade || data.Epoch !== this.mConfirm.Epoch || data.Revision !== this.mConfirm.Revision || data.Visit !== this.mConfirm.Visit)) this.cancel();
    this.mData = data;
    if (!data.Available) { this.reset(); return; }
    if (this.mTooltip) this.mTooltip.hide();
    this.mBalance.find('span').text(data.Balance);
    this.mBalance.find('.oe-balance-label').text(data.Balance === 1 ? 'Tally' : 'Tallies');
    this.tip(this.mBalance, 'Tallies. Claims honoured by the Exchange.');
    this.mBroker.attr('src', 'coui://' + data.Portrait).attr('alt', data.Broker);
    this.mBrokerName.text(data.Broker);
    var meeting = data.ActiveVisit ? 'Near ' + data.Meeting + '. Leaves on day ' + data.Expires + '.' : 'Last seen near ' + data.Meeting + '.';
    if (data.ActiveVisit && !data.Near) meeting += ' Meet here to trade.';
    this.mMeeting.empty();
    $('<span class="oe-meeting-place"></span>').text(data.ActiveVisit ? data.Meeting : 'Departed').appendTo(this.mMeeting);
    if (data.ActiveVisit) $('<span class="oe-meeting-expiry"></span>').text('Leaves day ' + data.Expires).appendTo(this.mMeeting);
    this.tip(this.mMeeting, meeting);
    this.mNotice.text('').hide();
    if (data.Notice && (data.Blocked || (data.JobCleanupPending && data.JobStatus !== 'active' && data.JobStatus !== 'spawning'))) this.tip(this.mNotice.text('Needs review').show(), data.Notice);
    this.renderGoodsSection(data);
    var copy = this.jobSummary(data);
    var nextAction = this.renderWork(data, conversationOpen, copy);
    this.renderLedger(data, claimsOpen, copy, nextAction);
    this.conversationLayout();
    this.mTradeButton.prop('disabled', !data.Trade);
    if (!data.Trade) this.mTab = 'account';
    // Do not cancel a live confirmation on a no-op refresh.
    this.mTrade.toggle(this.mTab === 'trade'); this.mAccount.toggle(this.mTab === 'account');
    this.mGoods.toggle(this.mTab === 'goods');
    this.mGoodsButton.attr('aria-selected', this.mTab === 'goods' ? 'true' : 'false');
    this.mTradeButton.attr('aria-selected', this.mTab === 'trade' ? 'true' : 'false');
    this.mAccountButton.attr('aria-selected', this.mTab === 'account' ? 'true' : 'false');
    if (this.mConfirm !== null) {
        if (!this.mConfirm.Job) this.purchasePermission(this.findOffer(this.mConfirm));
        else {
            var pendingJob = null;
            $.each(data.Jobs, function (i, job) { if (job.Kind === self.mConfirm.Kind) pendingJob = job; });
            this.jobPermission(pendingJob);
        }
    }
    if (data.Message) this.tip(this.mStatus.text(data.Message.split('. ')[0]), data.Message);
    if (this.mIsVisible && this.mConfirm === null && !$.contains(this.mContainer[0], document.activeElement)) {
        var restore = focusConversation && conversationOpen ? this.mWork.find('.oe-thread-choice').filter(function () { return $(this).attr('data-choice') === focusChoice && !this.disabled; }) : focusOffer !== undefined ? this.mOffers.find('[data-offer="' + parseInt(focusOffer, 10) + '"]') : focusWork ? this.mWork.find(focusWork) : $();
        if (focusStockChannel !== undefined && sameVisit) restore = this.mGoodsOffers.find('.oe-offer').filter(function () { return $(this).attr('data-stock-channel') === focusStockChannel && $(this).attr('data-stock-row') === focusStockRow; });
        if (focusPlan !== undefined) restore = restore.filter(function () { return $(this).attr('data-plan') === focusPlan; });
        if (focusClaims && sameVisit) restore = this.mAccount.find('.oe-claims summary');
        if (focusConversation && conversationOpen && !restore.length) restore = this.mWork.find('.oe-thread summary');
        if (restore.is(':visible') && !restore.prop('disabled')) restore.focus(); else this.mContainer.focus();
    }
};
OldExchangeScreen.prototype.conversationLayout = function () {
    var open = this.mWork.find('.oe-thread').prop('open') === true;
    this.mOffers.toggle(!open); this.mWork.find('.oe-job,.oe-empty').toggle(!open);
    this.mWork.find('.oe-thread summary').attr('aria-expanded', open ? 'true' : 'false');
    this.layout();
};
OldExchangeScreen.prototype.refresh = function (data) {
    if (!this.mContainer) return;
    var serialized = JSON.stringify(data);
    if (serialized !== this.mLast || this.mBusy) {
        this.mLast = serialized;
        this.mBusy = false;
        this.render(data);
    }
    this.mLauncher.toggle(data.Available === true && data.Launcher === true && !this.mIsVisible);
    this.mLauncherIcon.attr('src', data.Trade ? 'coui://gfx/ui/icons/asset_money.png' : 'coui://gfx/ui/icons/asset_business_reputation.png');
    this.mLauncherLabel.text(data.Trade ? 'Meet broker' : 'Exchange ledger');
    this.mLauncher.prop('disabled', false).attr({'aria-label': data.Trade ? 'Meet the Old Exchange broker' : 'Open the Old Exchange ledger', 'title': data.Trade ? 'Trade, work and your account with the Old Exchange' : 'Your account and current obligation. Trading resumes when you meet a broker.'});
    this.layout();
};
OldExchangeScreen.prototype.show = function (data) {
    if (!data.Available || !data.Visible) { this.reset(); return; }
    this.mTab = data.Trade ? (data.Goods !== undefined ? 'goods' : 'trade') : 'account';
    this.mGoodsPage = 0;
    this.mBusy = false; this.mStatus.text(''); this.render(data);
    this.mContainer.show(); this.mLauncher.hide(); this.mIsVisible = true; this.layout();
    this.mBody.scrollTop(0); this.notifyBackendOnShown(); this.mContainer.focus();
};
OldExchangeScreen.prototype.hide = function () {
    this.cancel(); this.mContainer.hide(); this.mIsVisible = false; this.mBusy = false;
    this.notifyBackendOnHidden();
};
OldExchangeScreen.prototype.reset = function () {
    if (this.mContainer) this.hide();
    if (this.mLauncher) this.mLauncher.hide();
    this.mData = null; this.mLast = ''; this.mBusy = false;
};
OldExchangeScreen.prototype.confirm = function (offer) {
    if (!offer.CanInspect || this.mBusy) return;
    if (this.mTooltip) this.mTooltip.hide();
    this.mConfirmFocus = document.activeElement;
    this.mConfirm = this.request(); this.mConfirm.Index = offer.Index;
    if (offer.Channel) this.mConfirm.Channel = offer.Channel;
    this.mConfirm.Refit = offer.Kind === 'refit';
    this.destroyRefitLists(); this.mRefit.empty().toggle(this.mConfirm.Refit);
    this.mConfirmation.find('h2').text(offer.Status === 'sold' ? offer.Name + ' (purchased)' : offer.Kind === 'refit' ? 'Refit armor' : offer.Name);
    this.mConfirmText.text((offer.Price === 0 ? 'Reserved. No Tallies due.' : 'Cost: ' + offer.Price + (offer.Price === 1 ? ' Tally.' : ' Tallies.')) + (offer.Text ? ' ' + offer.Text : ''));
    this.mConfirmDetails.text(offer.Details || '').toggle(!!offer.Details); this.mCancel.children('.oe-plate-label').text('Back');
    if (this.mConfirm.Refit) {
        this.mConfirmText.empty(); this.price(offer.Price, this.mConfirmText);
        this.tip(this.icon('ui/icons/papers.png', this.mConfirmText, 'oe-symbol oe-refit-terms'), offer.Details || offer.Text).attr('tabindex', '0').attr('role', 'img').attr('aria-label', 'Refit terms');
        this.mConfirmDetails.hide();
    }
    this.mCommit.children('.oe-plate-label').text(offer.Kind === 'refit' ? 'Refit' : offer.Price === 0 ? 'Collect' : 'Buy'); this.purchasePermission(offer);
    this.mConfirmation.show();
    this.mConfirmation.find('h2').focus(); this.mConfirmation.find('.oe-confirm-box').scrollTop(0);
    this.layout();
};
OldExchangeScreen.prototype.purchasePermission = function (offer) {
    if (!offer) { this.permission(false, 'This claim is no longer available.', 'Confirm purchase'); return; }
    if (this.mConfirm && this.mConfirm.Refit) { this.renderRefit(offer); return; }
    this.permission(offer.CanBuy, offer.Reason || '', 'Confirm purchase');
};
OldExchangeScreen.prototype.renderRefitColumns = function (offer, request, data) {
    var self = this, picked = {donor: null, recipient: null};
    var columns = $('<div class="oe-refit-columns"></div>').appendTo(this.mRefit);
    $.each([{role:'Donor', title:'From', rows:data.Donors}, {role:'Recipient', title:'To', rows:data.Recipients}], function (i, group) {
        var column = $('<div class="oe-refit-column"></div>').appendTo(columns);
        $('<h3></h3>').text(group.title).appendTo(column);
        var list = self.refitList(column, group);
        if (!group.rows.length) $('<p>No stash armor</p>').appendTo(list);
        $.each(group.rows, function (n, piece) {
            var selected = request[group.role] === piece.Token && piece.Available;
            if (selected) { if (group.role === 'Donor') picked.donor = piece; else picked.recipient = piece; }
            var button = $('<button type="button" class="oe-refit-piece"></button>').prop('disabled', !piece.Available || self.mBusy)
                .attr('data-refit-role', group.role).attr('data-refit-token', piece.Token).attr('aria-pressed', selected ? 'true' : 'false').appendTo(list);
            var art = $('<span class="oe-refit-art"></span>').appendTo(button);
            $('<img alt="">').attr('src', 'coui://gfx/' + piece.Icon).appendTo(art);
            if (piece.Overlay) $('<img class="oe-refit-overlay" alt="">').attr('src', 'coui://gfx/' + piece.Overlay).appendTo(art);
            var copy = $('<span class="oe-refit-copy"></span>').appendTo(button);
            $('<strong></strong>').text(piece.Name).appendTo(copy);
            $('<span></span>').text('#' + piece.Position).appendTo(copy);
            if (piece.Maximum !== undefined) { var armor = $('<span></span>').appendTo(copy); self.icon('ui/icons/armor_body.png', armor); $('<span class="oe-armor-value"></span>').text(Math.floor(piece.Armor) + '/' + Math.floor(piece.Maximum)).appendTo(armor); }
            self.tip(button, piece.Name + '\n' + (piece.Reason || (group.role === 'Donor' ? piece.Upgrade : 'Bare armor'))).on('click.oe', function () { request[group.role] = piece.Token; self.renderRefit(offer); });
        });
    });
    return picked;
};
OldExchangeScreen.prototype.renderRefitPreview = function (offer, donor, recipient) {
    var self = this;
    var preview = $('<div class="oe-refit-preview" role="status" aria-live="polite"></div>').appendTo(this.mRefit);
    if (donor && recipient) {
        var attachment = $('<p class="oe-refit-attachment" tabindex="0"></p>').text(donor.Upgrade).appendTo(preview), changed = 0, details = [];
        var transferWeight = donor.ClampedWeight ? -Math.min(2, Math.max(0, -recipient.Fatigue)) : donor.BonusFatigue;
        $.each([{role:'From', piece:donor, armor:donor.BaseArmor, fatigue:donor.BaseFatigue}, {role:'To', piece:recipient, armor:recipient.Maximum + donor.BonusArmor, fatigue:recipient.Fatigue - transferWeight}], function (i, change) {
            details.push(change.role + ' #' + change.piece.Position + ': ' + change.piece.Name + '\nArmor: ' + change.piece.Maximum + ' > ' + change.armor + '\nFatigue: ' + change.piece.Fatigue + ' > ' + change.fatigue);
            var armorChanged = change.piece.Maximum !== change.armor, fatigueChanged = change.piece.Fatigue !== change.fatigue;
            if (!armorChanged && !fatigueChanged) return;
            changed++;
            var line = $('<p class="oe-refit-delta"></p>').appendTo(preview);
            $('<span class="oe-refit-role"></span>').text(change.role + ' #' + change.piece.Position).appendTo(line);
            self.tip(line, change.piece.Name + '. Both armors remain yours.');
            if (armorChanged) { var armor = $('<span class="oe-refit-stat"></span>').appendTo(line); self.icon('ui/icons/armor_body.png', armor); $('<span></span>').text('Armor ' + change.piece.Maximum + ' → ' + change.armor).appendTo(armor); }
            if (fatigueChanged) { var fatigue = $('<span class="oe-refit-stat"></span>').appendTo(line); self.icon('ui/icons/fatigue.png', fatigue); $('<span></span>').text('Fatigue ' + change.piece.Fatigue + ' → ' + change.fatigue).appendTo(fatigue); }
        });
        self.tip(attachment, details.join('\n\n') + '\nBoth armors remain yours.');
        if (!changed) $('<p class="oe-refit-no-stat-change">Attachment transfer only.</p>').appendTo(preview);
    } else if (!offer.Reason) $('<p>Choose both armors.</p>').appendTo(preview);
};
OldExchangeScreen.prototype.renderRefit = function (offer) {
    var request = this.mConfirm, data = this.mData.Refit;
    var focused = $(document.activeElement), focusRole = focused.attr('data-refit-role'), focusToken = focused.attr('data-refit-token');
    var box = this.mConfirmation.find('.oe-confirm-box'), boxTop = box.scrollTop(), positions = {};
    this.mRefit.find('.oe-refit-list').each(function () { positions[$(this).attr('data-refit-list')] = this.scrollTop; });
    var donor = null, recipient = null;
    this.destroyRefitLists();
    this.mRefit.empty().show();
    if (offer.Status !== 'open') { this.mRefit.hide(); this.permission(false, offer.Reason || 'This appointment is unavailable.', 'Confirm refitting'); return; }
    if (data) {
        var picked = this.renderRefitColumns(offer, request, data);
        donor = picked.donor;
        recipient = picked.recipient;
    }
    if (!donor) request.Donor = 0;
    if (!recipient) request.Recipient = 0;
    this.renderRefitPreview(offer, donor, recipient);
    this.permission(offer.CanBuy && donor !== null && recipient !== null, offer.Reason || '', 'Confirm refitting');
    this.layout();
    if (focusRole && focusToken) {
        var restore = this.mRefit.find('[data-refit-role="' + focusRole + '"][data-refit-token="' + parseInt(focusToken, 10) + '"]');
        if (restore.is(':visible:enabled')) restore.focus(); else if (this.mIsVisible) this.mCancel.focus();
    }
    // Rebuilding one selector must preserve both lists, including the untouched column.
    this.mRefit.find('.oe-refit-native-list').each(function () {
        var list = $(this), role = list.aciScrollBar('container').attr('data-refit-list');
        list.trigger('scroll', {top: positions[role] || 0});
    });
    // A withdrawn focused selection/commit moves to Cancel; let that safe fallback scroll into view.
    if (document.activeElement !== this.mCancel[0] || focused[0] === this.mCancel[0]) box.scrollTop(boxTop);
};
OldExchangeScreen.prototype.jobPermission = function (job) {
    var available = job !== null && job.Available === true;
    this.permission(available, available ? '' : 'This assignment is no longer available. Review the current visit.', 'Accept assignment');
};
OldExchangeScreen.prototype.permission = function (allowed, reason, title) {
    var hadCommitFocus = document.activeElement === this.mCommit[0];
    this.mCanCommit = allowed === true;
    this.mCommit.prop('disabled', !this.mCanCommit).attr('title', reason || title);
    this.mConfirmReason.text(reason);
    if (hadCommitFocus && !this.mCanCommit) this.mCancel.focus();
};
OldExchangeScreen.prototype.confirmJob = function (job) {
    if (!job.Available || this.mBusy) return;
    if (this.mTooltip) this.mTooltip.hide();
    this.mConfirmFocus = document.activeElement;
    this.mConfirm = this.request(); this.mConfirm.Job = true; this.mConfirm.Kind = job.Kind; if (job.Plan) this.mConfirm.Plan = job.Plan;
    this.mConfirmation.find('h2').text(job.Name);
    this.mConfirmText.text(job.Terms + '\nYou can take one job per visit. Failure pays nothing.');
    this.mConfirmDetails.hide(); this.mCancel.children('.oe-plate-label').text('Back');
    this.mRefit.hide();
    this.mCommit.children('.oe-plate-label').text('Accept'); this.jobPermission(job);
    this.mConfirmation.show(); this.mConfirmation.find('h2').focus(); this.mConfirmation.find('.oe-confirm-box').scrollTop(0);
    this.layout();
};
OldExchangeScreen.prototype.cancel = function () {
    var restore = this.mConfirmFocus; this.mConfirmFocus = null;
    this.mConfirm = null;
    this.mCanCommit = false;
    this.destroyRefitLists(); if (this.mRefit) this.mRefit.empty();
    if (this.mConfirmation) this.mConfirmation.hide();
    if (restore && this.mIsVisible && this.mContainer) {
        if ($.contains(this.mContainer[0], restore) && $(restore).is(':visible') && $(restore).attr('aria-disabled') !== 'true' && !$(restore).prop('disabled')) $(restore).focus();
        else this.mContainer.focus();
    }
};
OldExchangeScreen.prototype.commit = function () {
    if (this.mConfirm === null || this.mBusy || !this.mCanCommit) return;
    var request = this.mConfirm, method = request.Job ? 'onAcceptJob' : 'onPurchase';
    this.mBusy = true; this.mCommit.prop('disabled', true);
    this.cancel(); this.call(method, request);
};
OldExchangeScreen.prototype.trapFocus = function (event) {
    var area = this.mConfirm !== null ? this.mConfirmation : this.mContainer;
    var buttons = area.find('button:enabled, summary, [tabindex="0"]').filter(':visible'), first = buttons.first()[0], last = buttons.last()[0];
    if (!first) return;
    if (buttons.index(document.activeElement) === -1) { event.preventDefault(); $(event.shiftKey ? last : first).focus(); }
    else if (event.shiftKey && document.activeElement === first) { event.preventDefault(); $(last).focus(); }
    else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); $(first).focus(); }
};
OldExchangeScreen.prototype.destroyDIV = function () {
    this.cancel(); this.mIsVisible = false; this.mData = null; this.mLast = ''; this.mBusy = false;
    this.destroyNativeList(this.mBodyList); this.destroyNativeList(this.mConfirmList);
    this.mBodyList = null; this.mConfirmList = null;
    $(document).off('.oldExchange');
    $(window).off('.oldExchange'); this.mPanel = null;
    if (this.mLauncher) this.mLauncher.remove(); this.mLauncher = null;
    MSUUIScreen.prototype.destroyDIV.call(this);
};
registerScreen('OldExchangeScreen', new OldExchangeScreen());
