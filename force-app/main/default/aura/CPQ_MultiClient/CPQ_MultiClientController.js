({
  doInit: function(component, event, helper) {
    utils.log('CPQ_MultiClient init');
    helper.fetchSalesLineHeaders(component);
    if (component.get('v.sObjectName ') === 'Contract' || component.get('v.quoteType') === 'Amendment'){
      component.set('v.disabled', true);
    }
  },

  onSLHChange: function(component, event, helper) {
    var params = event.getParams();
    if (params.type === 'searchTermChanged') {
      return;
    }
    component.set('v.selectedItem', params.selectedItem);

    // Ensure edited named are reset back if user edited then changed SLH
    var slhList = component.get('v.existingSLHListOptions');

    slhList.forEach(function(slh) {
      slh.label = slh.record.ZVP_Short_Name__c
    });

    component.set('v.existingSLHListOptions', slhList);


    component
      .getEvent('CPQ_EV_MultiClientChange')
      .setParams({
        action: 'slhChanged',
        salesLineHeader: params.selectedItem.record
      })
      .fire();
  },

  onRadioChange: function(component, event, helper) {
    var value = event.getParam('value');
    utils.log('value', value);
    utils.log('radioValue', component.get('v.radioValue'));

    /**
     * If user changes to new multi-client deal, fire event
     *  If original SLH IS MC, then we will create a new SLH
     *  If original SLH IS NOT MC, then the original SLH will be used
     */
    if (value === 'newmcdeal') {
      component
        .getEvent('CPQ_EV_MultiClientChange')
        .setParams({
          action: 'resetMultiClient'
        })
        .fire();
    }
  },

  getSalesLineHeaderQuoteCount: function(component, event, helper) {
    var params = event.getParam('arguments');
    var slhList = component.get('v.existingSLHListOptions');

    if (params) {
      // 1. find the record that matches the slhId
      var slh = slhList.find(function(slhOption) {
        return slhOption.name === params.slhId;
      });

      // 2. consolidate quote lines along requireby__id to get quote count 
      var quoteList = _.union(
        slh.record.Quote_Lines__r.map(function(quoteLine) {
          return quoteLine.SBQQ__Quote__c;
        })
      );

      return quoteList.length;
    }
  },

  dismissDisable: function(component, event, helper) {
    component.set('v.disabledDismissed', true);
  },

  editDealName: function(component, event, helper) {
    component.set('v.tempDealName', component.get('v.selectedItem').label);
    component.set('v.editDealName', true);
  },

  cancelEditDealName: function(component, event, helper) {
    component.set('v.editDealName', false);
  },

  saveDealName: function(component, event, helper) {
    component.set('v.editDealName', false);

    var salesLineHeader = component.get('v.salesLineHeader');
    var selectedItem = component.get('v.selectedItem');

    if ( component.get('v.tempDealName') == ""){
      window.alert('Multi-Client Deal Name is Required.');
      return;
    }
    salesLineHeader.ZVP_Short_Name__c = component.get('v.tempDealName');

    selectedItem.label = component.get('v.tempDealName');
    component.set('v.salesLineHeader', salesLineHeader);
    component.set('v.selectedItem', selectedItem);
  },

  onMultiClientToggle: function(component, event, helper) {
    var value = component.get('v.isMultiClient');

    /**
     * If MC is disabled
     *  If original SLH IS MC, then a new SLH will be created
     */
    if (!value) {
      component.set('v.radioValue', null);
      component.set('v.selectedItem', null);
      component
        .getEvent('CPQ_EV_MultiClientChange')
        .setParams({
          action: 'multiClientDisabled'
        })
        .fire();
    } else {
      component
        .getEvent('CPQ_EV_MultiClientChange')
        .setParams({
          action: 'multiClientEnabled'
        })
        .fire();

      var salesLineHeader = component.get('v.salesLineHeader');
      var existingSlhId = salesLineHeader && salesLineHeader.ZVP_Multi_Client_Flag__c ? salesLineHeader.Id : null;
      console.log('existingSlhId:' + existingSlhId);
      var options = component.get('v.existingSLHListOptions');

      if (existingSlhId) {
        var selectedItem = options.find(function(slh) {
          console.log('slh.name:' + slh.name);
          return slh.name === existingSlhId;
        });

        // if we don't match the Sales Line Header to an existing one in our list, it means we just turned multi-client on 
        console.log('selectedItem:' + selectedItem);
        if (selectedItem){
          component.set('v.selectedItem', selectedItem);
          component.set('v.radioValue', 'existingmcdeal');
        }
      }
    }
  }
});