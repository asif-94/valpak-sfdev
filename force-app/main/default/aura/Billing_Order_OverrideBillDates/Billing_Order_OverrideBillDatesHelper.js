/**
 * Created by austinturner on 10/4/18.
 */
({

    initData: function(component, recordId, sObjectName) {
        recordId = recordId || component.get('v.recordId');
        sObjectName = sObjectName || component.get('v.sObjectName');
        utils.log('sobjectname: ' + sObjectName);
        var accountId = null;
        var orderOrContractId = null;
        if(sObjectName == 'Account'){
            accountId = recordId;
        } else {
            orderOrContractId = recordId;
        }
        var self = this;
        self.callApex(component, {
            name: 'getCombinedBundles',
            params: { orderOrContractId: orderOrContractId, idType: sObjectName, accountId: accountId }
        })
            .then(function(orderItems) {
                utils.log('orderItems', orderItems);
                component.set('v.orderItems', orderItems);
                component.set('v.orderItemTreeAll', self.buildTree(component, orderItems));
                //call filter to set orderItemTree to either filtered list or all
                self.filterCompleted(component, component.get('v.orderItemTreeAll'), component.get('v.includeCompleted'));
                //component.set('v.orderItemTree', self.buildTree(component, orderItems));
                component.set('v.loading', false);
            })
            .catch(function(err) {
                console.log('err', err);
                utils.log('err', err);
                component.set('v.loading', false);
                component.set('v.errorMessage', err.message || 'An unexpected error has occurred, please contact an administrator.');
            });
    },

    checkAuthorization: function(component, recordId, sObjectName) {
        var self = this;
        self.callApex(component, {
            name: 'isOverRideBillingDatesAllowed'
        })
            .then(function(AuthSts) {
                utils.log('OverRideBillingDatesAllowed', AuthSts);
                component.set('v.OverRideBillingDatesAllowed', AuthSts);
            })
            .catch(function(err) {
                console.log('err', err);
                utils.log('err', err);
                component.set('v.loading', false);
                component.set('v.errorMessage', err.message || 'An unexpected error has occurred, please contact an administrator.');
            });
    },

    buildTree: function(component, orderItems) {
        var helper = this;
        var outputOrderItems = [];

        /** Helper function to find original non-revised line **/
        //not really needed as revisions always point to original order product regardless of number of amendments
        var getOriginalItem = function(groupedById, currRevisedId) {
            var isRevised = true;
            while (isRevised) {
                if (groupedById[currRevisedId] && groupedById[currRevisedId].record.SBQQ__RevisedOrderProduct__c) {
                    currRevisedId = groupedById[currRevisedId].record.SBQQ__RevisedOrderProduct__c;
                } else {
                    return groupedById[currRevisedId];
                }
            }
        };

        /* Get top parent given order item */
        var getTopItem = function(groupedById, currChildId) {
            var ischild = true;
            while (ischild) {
                if (groupedById[currChildId] && groupedById[currChildId].record.SBQQ__RequiredBy__c) {
                    currChildId = groupedById[currChildId].record.SBQQ__RequiredBy__c;
                } else {
                    return groupedById[currChildId];
                }
            }
        };

        Object.keys(orderItems).forEach(function(bundleKey) {
            var orderItemBundleLines = orderItems[bundleKey];
            var groupedById = _.groupBy(orderItemBundleLines, 'Id');

            // transform line to remove array and build grouped wrapper object instead of grouped arrays
            Object.keys(groupedById).forEach(function(key) {
                var record = groupedById[key][0];
                groupedById[key] = {
                    record: record,
                    id: record.Id,
                    OrderItemNumber: record.OrderItemNumber,
                    ServiceDate: record.ServiceDate,
                    chargeType: record.SBQQ__ChargeType__c,
                    InvRunStatus: record.blng__InvoiceRunProcessingStatus__c,
                    label: record.Product2.Name,
                    totalAmount: record.ZVP_Total_Amount_With_Tax__c,
                    estNextCharge: record.ZVP_Estimated_Next_Charge_Amount__c, 
                    bundleTotalAmount: record.ZVP_Total_Amount_With_Tax__c,
                    bundleEstNextCharge: record.ZVP_Estimated_Next_Charge_Amount__c, 
                    totalQuantity: record.SBQQ__OrderedQuantity__c, 
                    userOverrideDate: record.blng__OverrideNextBillingDate__c,
                    isDirty: false,
                    isTop: false,
                    isTotal: false,
                    hasChildren: false,
                    hasRevisions: false,
                    recordsToUpdate: [],
                    children: [],
                    revisedLines: [],
                    isCompletedBundle: record.blng__InvoiceRunProcessingStatus__c=='Completed' || record.blng__InvoiceRunProcessingStatus__c=='Will Not Invoice' // updated based on children
                };
            });

         orderItemBundleLines.forEach(function(item) {
            utils.log('Id: ' + item.Id + ' number: ' + item.OrderItemNumber );    
                //if amendment
                if (item.SBQQ__RevisedOrderProduct__c && groupedById[item.SBQQ__RevisedOrderProduct__c]) {
                        //add as child to original order product
                        groupedById[item.SBQQ__RevisedOrderProduct__c].revisedLines.push(groupedById[item.Id]);
                        groupedById[item.SBQQ__RevisedOrderProduct__c].children.unshift(groupedById[item.Id]); //add amendment as child
                        if(item.blng__InvoiceRunProcessingStatus__c != 'Completed' && item.blng__InvoiceRunProcessingStatus__c != 'Will Not Invoice'){
                            groupedById[item.SBQQ__RevisedOrderProduct__c].isCompletedBundle = false;
                        }
                        utils.log('revised: ' + groupedById[item.SBQQ__RevisedOrderProduct__c].id);
                        
                        //update bundle totals
                        var topParent = getTopItem(groupedById, groupedById[item.SBQQ__RevisedOrderProduct__c].id);
                        topParent.bundleTotalAmount = topParent.bundleTotalAmount + item.ZVP_Total_Amount_With_Tax__c;
                        topParent.bundleEstNextCharge = topParent.bundleEstNextCharge + item.ZVP_Estimated_Next_Charge_Amount__c;
                    
                // else child original order product
                } else if (item.SBQQ__RequiredBy__c) {

                        groupedById[item.SBQQ__RequiredBy__c].children.push(groupedById[item.Id]);
                        if(item.blng__InvoiceRunProcessingStatus__c != 'Completed' && item.blng__InvoiceRunProcessingStatus__c != 'Will Not Invoice'){
                            groupedById[item.SBQQ__RequiredBy__c].isCompletedBundle = false;
                        } 
                        utils.log('required: ' + groupedById[item.SBQQ__RequiredBy__c].id);

                        //update bundle totals
                        var topParent = getTopItem(groupedById, groupedById[item.SBQQ__RequiredBy__c].id);
                        topParent.bundleTotalAmount = topParent.bundleTotalAmount + item.ZVP_Total_Amount_With_Tax__c;
                        topParent.bundleEstNextCharge = topParent.bundleEstNextCharge + item.ZVP_Estimated_Next_Charge_Amount__c;

                //else parent original order product   
                } else {
                    // top level bundle - push to output array
                    groupedById[item.Id].isTop = true;
                    outputOrderItems.push(groupedById[item.Id]);
                    utils.log('top: ' + item.id);
                }
            });
            

            Object.keys(groupedById).forEach(function(key) {
                var currItem = groupedById[key];
                
                currItem.hasChildren = currItem.children.length > 0;
                currItem.hasRevisions = currItem.revisedLines.length > 0;
                
                if(currItem.hasChildren){
                    //set top level isComplete to false if any child is incomplete
                    currItem.children.forEach(function(child){
                        if(!child.isCompletedBundle) currItem.isCompletedBundle = false;
                    }); 
                    if(currItem.isTop){
                        //add bundle total as last child
                        var rowTotals = [];
                        rowTotals.isTotal = true;
                        rowTotals.record = null;
                        rowTotals.id = null; //currItem.OrderItemNumber + 'totals';
                        rowTotals.OrderItemNumber = null; 
                        rowTotals.ServiceDate = null;
                        rowTotals.chargeType = null;
                        rowTotals.InvRunStatus = null;
                        rowTotals.label = 'Totals';
                        rowTotals.totalAmount = currItem.bundleTotalAmount;
                        rowTotals.estNextCharge =  currItem.bundleEstNextCharge; //wip to calculate
                        rowTotals.totalQuantity = null; 
                        rowTotals.userOverrideDate = null;
                        rowTotals.isDirty = false;
                        rowTotals.isTop = false;
                        rowTotals.hasChildren = false;
                        rowTotals.hasRevisions = false;
                        currItem.children.push(rowTotals); 
                    }
                }
                //if parent iccomplete = false then push down to all children
                if(currItem.isCompletedBundle == false) {
                    currItem.children.forEach(function(child){
                        child.isCompletedBundle = false;
                    });
                }


            });

        });

        helper.setInitOverrideDateUsingCurrentOrder(outputOrderItems, helper);

        utils.log('outputOrderItems', outputOrderItems);

        return outputOrderItems;
    },

    getAllItemsFromTree: function(helper, items, retArr) {
        retArr = retArr || [];
        utils.log('items for each', items);
        items.forEach(function(item) {
            if(retArr.includes(item) != true){ 
                retArr.push(item);
            }
            if (item.hasChildren) {
                helper.getAllItemsFromTree(helper, item.children, retArr);
            }
            if (item.hasRevisions) {
                helper.getAllItemsFromTree(helper, item.revisedLines, retArr);
            }
        });
        
        return retArr;
    },

    /**
     * In some cases where some order items have been invoiced and other lines have not been invoiced
     * We always want to favor the override date from a non-invoiced line on the off-chance that the date could be different
     * Since a user cannot change the override date on lines that have been invoiced, we want to show the data that the user can actually update
     */
    setInitOverrideDateUsingCurrentOrder: function(items, helper) {
        items.forEach(function(item) {
   
            if(item.record==null){ 
                item.userOverrideDate = null;
            } else {
                // See if line has posted invoices, if so look for another revised line that does not have posted invoices
                if (item.record.blng__InvoiceRunProcessingStatus__c != 'Pending Billing' && item.revisedLines.length > 0) {
                    var nonInvoicedOrderItem = item.revisedLines.find(function(revisedItem) {
                        return revisedItem.record.blng__InvoiceRunProcessingStatus__c === 'Pending Billing' ;
                    });
                    // If another line was found, use that override date to display in the UI
                    if (nonInvoicedOrderItem) {
                        item.userOverrideDate = nonInvoicedOrderItem.userOverrideDate;
                    }
                }
                // Recursively check all children lines
                if (item.children.length > 0) {
                    helper.setInitOverrideDateUsingCurrentOrder(item.children, helper);
                }
            }
        });
    },

    setOverrideOnChildrenAndRevisions: function(helper, item, value) {
        utils.log('set ONBD called');
        
        if(item.record != null) {
            item.userOverrideDate = value;
            item.isDirty = item.record.blng__OverrideNextBillingDate__c !== item.userOverrideDate;
        }
        if (item.hasChildren) {
            item.children.forEach(function(child) {
                helper.setOverrideOnChildrenAndRevisions(helper, child, value);
            });
        }
        if (item.hasRevisions) {
            item.revisedLines.forEach(function(revision) {
                helper.setOverrideOnChildrenAndRevisions(helper, revision, value);
            });
        }
    },

    onUndo: function(component, helper, items) {
        helper.getAllItemsFromTree(helper, items).forEach(function(item) {
            if(item.record==null){ 
                item.userOverrideDate = null;
            } else {
                item.userOverrideDate = item.record.blng__OverrideNextBillingDate__c;
            }
            item.isDirty = false;
        });
    },

    save: function(component, helper, items) {
        var self = this;
        var allItems = helper.getAllItemsFromTree(helper, items).filter(function(item) {
            return item.isDirty;
        });
        var initSize = allItems.length;

        var itemsToUpdate = allItems
            .filter(function(item) {
                return item.record.blng__InvoiceRunProcessingStatus__c  === 'Pending Billing';
            })
            .map(function(item) {
                return {
                    Id: item.id,
                    blng__OverrideNextBillingDate__c: item.userOverrideDate
                };
            }); 

        utils.log('itemsToUpdate', itemsToUpdate);

        helper.callApex(component, {
            name: 'saveOrderItems',
            params: { orderItemListJson: JSON.stringify(itemsToUpdate) }
        })
            .then(function() {
                if (initSize !== itemsToUpdate.length) {
                    component.set('v.informationMessage', 'Some order lines are Not Pending Billing and were not updated.');
                } else {
                    component.set('v.informationMessage', null);
                }
                self.initData(component);
            })
            .catch(function(err) {
                utils.log('err', err);
                component.set('v.errorMessage', err.message);
                component.set('v.loading', false);
            });
    },

    filterCompleted: function(component, items, includeCompl){
        //check includeCompl and set as orig list or filtered list
        console.log('includeComp: ' + includeCompl);
        console.log('component: ' + component);
        console.log('items: ' + items);
        if(includeCompl){
            //get all list
            component.set('v.orderItemTree', component.get('v.orderItemTreeAll'));
        } else {
            console.log('attempt filter');
            var filteredList = items.filter(item => item.isCompletedBundle == false);
            component.set('v.orderItemTree', filteredList);
        }
    },
    InvoiceNow: function(component, event, helper) {

        var recordId = component.get('v.recordId');
        var sObjectName = component.get('v.sObjectName');

        helper.callApex(component, {
            name: 'InvoiceNow',
            params: { recordId: recordId }
        })
            .then(function(runNowStatus) {
            utils.log('runNowStatus', runNowStatus);
            if ( runNowStatus === false){
                component.set('v.errorMessage', 'Failed to Schedule Invoice Scheduler. Contact Support.');  
                
            }
            else {
                component.set('v.informationMessage', 'Invoice Scheduler Scheduled to run in next 2 Minutes.');
            }
            component.set('v.loading', false);
            })
            .catch(function(err) {
                utils.log('err', err);
                component.set('v.errorMessage', err.message);
                component.set('v.loading', false);
            });
    }

});