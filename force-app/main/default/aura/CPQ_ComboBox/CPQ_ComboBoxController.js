/**
 * Created by austinturner on 3/13/18.
 */
({
    doInit: function(component, event, helper) {
        // Create a debounce function that can be invoked later - we want to ensure the same debounce fn is always used
        var onSearchChangeDebounce = function(component, event, helper) {
            if(event.target.value && event.target.value.length > 2) {
                if(!component.get('v.selectedItem') || (component.get('v.selectedItem') && component.get('v.selectedItem').label !== event.target.value)) {
                    helper.fireEvent(component, {type: 'searchTermChanged', searchTerm: event.target.value});
                    helper.disableAutocomplete();
                }
            }
        }
        window.onSearchChangeImmediate = onSearchChangeDebounce;
        window.onSearchChangeDebounce = _.debounce($A.getCallback(onSearchChangeDebounce), 500, { leading: true, maxWait: 700 });

        if(component.get('v.items') && component.get('v.searchText') && !component.get('v.selectedItem')) {
            component.set('v.selectedItem', component.get('v.items').find(function(item) { return item.label === component.get('v.searchText') }));
        }

        /**
         * Event listener on document to close for any outside clicks
         */
        component.closeMenu = $A.getCallback(function(ev) {
            if(ev.target && ev.target.id === 'combo-box') { return; }
            if (component.isValid()) {
                helper.closeComboBox(component);
            } else {
                window.removeEventListener('click', component.closeMenu);
            }
        });

        window.addEventListener('click', component.closeMenu);

        helper.filterItems(component);

    },
    onItemsChanged: function(component, event, helper) {
        helper.filterItems(component);
    },
    // onExternalChange: function(component, event, helper) {
    //     var searchText = component.set('v.searchText');
    //     var selectedItem = component.set('v.selectedItem');
    //     if(selectedItem && selectedItem.label !== searchText) {
    //         component.set('v.searchText', selectedItem.label);
    //     }
    // },
    onSearchFocus: function(component, event, helper) {
        utils.log('onSearchFocus()');
        event.preventDefault(); // ensure that window click listener is ignored
        $A.util.addClass(component.find('combo-box'), 'slds-is-open');
        helper.disableAutocomplete(component);
        // ensure we don't filter when initially opened.
        component.set('v.visibleItems', component.get('v.items'));
    },
    onKeydown: function(component, event, helper) {
        utils.log('onKeydown()' + event.keyCode);
        var keyCode = event.which || event.keyCode || 0;
        // User pressed tab or escape to leave the combo box
        if(keyCode === 9 || keyCode === 27) {
            $A.util.removeClass(component.find('combo-box'), 'slds-is-open');
            component.set('v.focusedItemIndex', 0);
        }
    },
    onSearchChange: function(component, event, helper) {
        utils.log('onSearchChange()' + event.keyCode);
        var keyCode = event.which || event.keyCode || 0;
        if(keyCode === 38 || keyCode === 40) { // up/down arrow
            event.preventDefault();
            $A.util.addClass(component.find('combo-box'), 'slds-is-open');
            helper.updateFocusedItem(component, keyCode);
            return;
        } else if(keyCode === 13) { // enter - select focused item
            event.preventDefault();
            window.onSearchChangeDebounce.cancel(); // cancel any outstanding debounce
            window.onSearchChangeDebounce(component, event, helper);
            helper.closeComboBox(component);
            var focusedItemIndex = component.get('v.focusedItemIndex');
            var visibleItems = component.get('v.visibleItems');
            $A.util.addClass(component.find('combo-box'), 'slds-is-open');
            //helper.disableAutocomplete(component);
            if(focusedItemIndex > visibleItems.length) {
                focusedItemIndex = visibleItems.length;
            }
            var item = visibleItems[focusedItemIndex];
            if(!item) {
                return;
            }
            component.set('v.visibleItems', component.get('v.items'));
            helper.fireEvent(component, {type: 'selectedItemChanged', selectedItem: item});
            component.set('v.searchText', item.label);
            component.set('v.selectedItem', item);
            $A.util.addClass(component.find('combo-box-input'), 'slds-combobox__input-value');
            helper.disableAutocomplete(component);
            return;
        }
        if(component.get('v.searchText') !== event.target.value) {
            helper.onSearchChange(component, event, helper);
            helper.disableAutocomplete(component);
            helper.filterItems(component);
        }
        $A.util.addClass(component.find('combo-box'), 'slds-is-open');
    },
    onSearchChangeImmediate: function(component, event, helper) {
        utils.log('onSearchChangeImmediate()' + event.keyCode);
        helper.onSearchChange(component, event, helper, true);
        helper.disableAutocomplete(component);
        $A.util.addClass(component.find('combo-box'), 'slds-is-open');
    },
    onSelection: function(component, event, helper) {
       // event.preventDefault(); // ensure that window click listener is ignored
        window.onSearchChangeDebounce.cancel(); // cancel any outstanding debounce
        window.onSearchChangeDebounce(component, event, helper);
        helper.closeComboBox(component);
        var itemName = event.currentTarget.id;
        var item = component.get('v.items').find(function(item) { return item.name === itemName });
        utils.log('found item', item);
        component.set('v.visibleItems', component.get('v.items'));
        if(component.get('v.selectedItem') !== item) {
            helper.fireEvent(component, {type: 'selectedItemChanged', selectedItem: item});
            component.set('v.searchText', item.label);
            component.set('v.selectedItem', item);
            $A.util.addClass(component.find('combo-box-input'), 'slds-combobox__input-value');
        }
        helper.disableAutocomplete(component);
    },
    onSearchClose: function(component, event, helper) {
        helper.closeComboBox(component);
        helper.disableAutocomplete(component);
    },
    onClear: function(component, event, helper) {
        component.set('v.searchText', null);
        component.set('v.selectedItem', null);
        helper.fireEvent(component, {type: 'selectedItemChanged', selectedItem: null});
    },
    onClearSearchTerm: function(component, event, helper) {
        component.set('v.searchText', null);
        component.set('v.selectedItem', null);
        $A.util.removeClass(component.find('combo-box-input'), 'slds-combobox__input-value');
        $A.util.removeClass(component.find('combo-box'), 'slds-is-open');
    },
})