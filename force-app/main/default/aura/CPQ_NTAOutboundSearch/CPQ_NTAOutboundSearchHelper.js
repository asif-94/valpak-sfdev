/**
 * Created by austinturner on 3/13/18.
 */
({
    searchAccounts: function(component, searchTerm, localFranchiseAcctId, bundleQuoteLineId) {
      return new Promise(function (resolve, reject) {
         // Get jobs from controller
         var action = component.get("c.getOutboundMarkets");

          action.setParams({
              searchTerm:  searchTerm,
              localFranchiseAcctId: localFranchiseAcctId,
              bundleQuoteLineId: bundleQuoteLineId,
          });

         action.setCallback(this, function(results) {
             utils.log('searchAccounts() results', results);
             if(results.getState() === 'SUCCESS') {
                 utils.log('results:', results.getReturnValue());
                 resolve(results.getReturnValue());
             } else if (results.getState() === 'ERROR') {
                 utils.log('searchAccounts() ERROR', results.getError());
                 $A.log("Errors", results.getError());
                 reject(results.getError());
             }
         });

         $A.enqueueAction(action);
     })
    },
})