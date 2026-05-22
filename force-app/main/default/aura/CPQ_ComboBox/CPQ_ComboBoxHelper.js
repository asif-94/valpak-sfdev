/**
 * Created by austinturner on 3/13/18.
 */
({

    onSearchChange: function(component, event, helper, isImmediate) {
        utils.log('onSearchChange()');
        component.set('v.searchText', event.target.value);

        var selectedItem = component.get('v.selectedItem');

        if (!selectedItem || selectedItem.name !== event.target.value) {
            $A.util.removeClass(component.find('combo-box-input'), 'slds-combobox__input-value');
        }

        $A.util.addClass(component.find('combo-box-input'), 'slds-combobox__input-value');

        if (isImmediate) {
            window.onSearchChangeDebounce.cancel();
            window.onSearchChangeImmediate(component, event, helper);
        } else {
            window.onSearchChangeDebounce(component, event, helper);
        }
    },
    filterItems: function(component) {
        var items = component.get('v.items', []);
        var searchText = component.get('v.searchText', '');
        var visibleItems = items;
        if (_.isString(searchText) && searchText.length > 0) {
            searchText = searchText.toLowerCase();
            visibleItems = items.filter(function(item) {
                //return item.label.toLowerCase().includes(searchText);
                return true;
            });
        }
        component.set('v.visibleItems', visibleItems);
    },
    //Payload: { type: 'searchTermChanged' | 'searchTermClear' | 'selectedItemChanged', searchTerm?: string, selectedItem?: Item };
    fireEvent: function(component, payload) {
        utils.log('Firing event - payload', payload);
        var extraMeta = component.get('v.extraMeta');
        if (extraMeta) {
            payload.extraMeta = extraMeta;
        }
        component.getEvent('CPQ_EV_ComboBox').setParams(payload).fire();
    },
    closeComboBox: function(component) {
        $A.util.removeClass(component.find('combo-box'), 'slds-is-open');
        if(component.get('v.selectedItem') && component.get('v.selectedItem').label !== component.get('v.searchText')) {
            component.set('v.searchText', component.get('v.selectedItem').label);
        }
    },
    disableAutocomplete: function(component) {
        // BUG: autocomplete kept getting enabled on every search for unknown reasons
        // Attempting to follow this, but it is not working: https://salesforce.stackexchange.com/questions/204520/how-to-set-autocomplete-off-in-lightning-form
        try {
            component.find('combo-box-input').getElement().setAttribute('autocomplete', 'off');
            document.getElementById('combo-box').setAttribute('autocomplete', 'off');

            component.find('combo-box-form').getElement().setAttribute('autocomplete', 'off');
            document.getElementById('combo-box-form').setAttribute('autocomplete', 'off');
        } catch (ex) {

        }
    },
    updateFocusedItem: function(component, keyCode) {
        var focusedItemIndex = component.get('v.focusedItemIndex');
        var items = component.get('v.visibleItems');
        if (keyCode === 38) { // up arrow
            focusedItemIndex = Math.max(0, focusedItemIndex - 1);
        } else if (keyCode === 40) { // down arrow
            focusedItemIndex = Math.min(component.get('v.visibleItems').length - 1, focusedItemIndex + 1);
        }
        component.set('v.focusedItemIndex', focusedItemIndex);
    }

});