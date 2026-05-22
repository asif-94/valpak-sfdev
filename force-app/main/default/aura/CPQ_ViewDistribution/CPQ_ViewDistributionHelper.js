/**
 * Created by austinturner on 5/21/18.
 */
({

    callApex: function(component, methodName, params) {
        return new Promise($A.getCallback(function (resolve, reject) {
            var action = component.get(methodName);

            if(params) {
                action.setParams(params);
            }



            action.setCallback(this, function(results) {
                utils.log(methodName + ' results', results);
                if(results.getState() === 'SUCCESS') {
                    utils.log('results:', results.getReturnValue());
                    resolve(results.getReturnValue());
                } else if (results.getState() === 'ERROR') {
                    utils.log('getQuoteLines() ERROR', results.getError());
                    $A.log("Errors", results.getError());
                    reject(results.getError());
                }
            });
            $A.enqueueAction(action);
        }));

    },


    checkForOpenAmendmentQuotes: function(component, contractId) {
        var _self = this;
        return new Promise(function (resolve, reject) {

           var action = component.get("c.checkForOpenAmendmentQuotes");

            action.setParams({
                contractId: contractId
            });

           action.setCallback(this, function(results) {
               utils.log('checkForOpenAmendmentQuotes() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('checkForOpenAmendmentQuotes() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       });
    },

    isQuoteDistChangeLocked: function(component, quoteId) {
        var _self = this;
        return new Promise(function (resolve, reject) {

           var action = component.get("c.isQuoteDistChangeLocked");

            action.setParams({
                quoteId: quoteId
            });

           action.setCallback(this, function(results) {
               utils.log('isQuoteDistChangeLocked() results', results);
               if(results.getState() === 'SUCCESS') {
                   utils.log('results:', results.getReturnValue());
                   resolve(results.getReturnValue());
               } else if (results.getState() === 'ERROR') {
                   utils.log('isQuoteDistChangeLocked() ERROR', results.getError());
                   $A.log("Errors", results.getError());
                   reject(results.getError());
               }
           });

           $A.enqueueAction(action);
       });
    },

    /**
     * Combine all assets onto a parent subscriptions
     * @param subscriptions
     * @returns {*}
     */
    groupAssetsByLatestQuoteLine: function(subscriptions) {
        subscriptions.forEach(function(subscription) {
            subscription.SBQQ__ChildAssets__r = _.values(subscription.SBQQ__ChildAssets__r.reduce(function(grouped, asset) {
                grouped[asset.SBQQ__LatestQuoteLine__c] = asset;
                return grouped;
            }, {}));
        });
        subscriptions.forEach(function(subscription) {
            subscription.SBQQ__ChildAssets__r = subscription.SBQQ__ChildAssets__r.filter(function(asset) {
                return asset.SBQQ__LatestQuoteLine__r.SBQQ__Quantity__c > 0;
            });
        });

        return subscriptions;
    },

    /**
     * Modify subscriptions into a structure that groups all the distribution types into either "local" or "outbound"
     * [{ parent: {...subscription}, local: {...asset}, outbound: {...asset} }]
     * If there are multiple assets for the same distribution type, the quote print qty fields are aggregated
     * (e.x. local + local taxable - will only show one entry in the UI and the "PRINT QTY" will include both assets > quoteline > print qty
     *
     * @param data
     * @returns {*}
     */
    createSubscriptionData: function(data) {
        utils.log('addNTASelectionsToAssets()', data);
        var subscriptions = this.groupAssetsByLatestQuoteLine(data.subscriptions.filter(function(subscription) { return !!subscription.SBQQ__ChildAssets__r }));
        var ntaSelections = data.ntaSelections;
        var groupedSubscriptions = subscriptions.map(function(subscription) {
            var output = {
                parent: subscription,
                dealname: (subscription.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c == undefined ? subscription.SBQQ__QuoteLine__r.SBQQ__ProductCode__c: subscription.SBQQ__QuoteLine__r.SBQQ__ProductCode__c + ' ' + subscription.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ),
 
                // Added later, here just to allow visualizing the structure
                // local: {},
                // outbound: {},
            };

            subscription.SBQQ__ChildAssets__r.reduce(function(accumulator, asset) {
                var distType = (asset.SBQQ__LatestQuoteLine__r.ZVP_Distribution_Type__c || asset.SBQQ__LatestQuoteLine__r.SBQQ__ProductOption__r.ZVP_Distribution_Type__c || utils.CONSTANTS.LOCAL).toLowerCase();
                if(!accumulator[distType]) {
                    accumulator[distType] = asset;
                    // This includes all
                    asset.Job_NTA_Selections__r = ntaSelections.filter(function(ntaSelection) {
                        return ntaSelection.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c === subscription.ZVP_Sales_Line_Header__c
                            && ntaSelection.ZVP_Distribution_Type__c === asset.SBQQ__LatestQuoteLine__r.ZVP_Distribution_Type__c;
                    });
                }
                output.dealname = asset.SBQQ__LatestQuoteLine__r.ZVP_QL_Deal_Name__c;
                return accumulator;
            }, output);
            return output;
        });
        utils.log('groupedSubscriptions', groupedSubscriptions);
        return groupedSubscriptions;
    },

    /**
     * Modify subscriptions into a structure that groups all the distribution types into either "local" or "outbound"
     * [{ parent: {...bundleQuoteLine}, local: {...quoteLine}, outbound: {...quoteLine} }]
     * If there are multiple quote lines for the same distribution type, the quote print qty fields are aggregated
     * (e.x. local + local taxable - will only show one entry in the UI and the "PRINT QTY" will include both quoteline > print qty
     *
     * @param data
     * @returns {*}
     */
    createQuoteLineData: function(quoteLines) {

        var quoteLineData = _.values(quoteLines.reduce(function(output, quoteLine) {
            if(!output[quoteLine.SBQQ__RequiredBy__c]) {
                output[quoteLine.SBQQ__RequiredBy__c] = {
                    parent: quoteLine.SBQQ__RequiredBy__r,
                    // Added later, here just to allow visualizing the structure
                    // local: {},
                    // outbound: {},
                }
            }

            var distType = (quoteLine.ZVP_Distribution_Type__c || quoteLine.SBQQ__ProductOption__r.ZVP_Distribution_Type__c || utils.CONSTANTS.LOCAL).toLowerCase();
            if(!output[quoteLine.SBQQ__RequiredBy__c][distType]) {
                output[quoteLine.SBQQ__RequiredBy__c][distType] = quoteLine;
            } else {
                // multiple lines with same distribution type, quantities are combined
                output[quoteLine.SBQQ__RequiredBy__c][distType].ZVP_Print_Dist_Qty__c += quoteLine.ZVP_Print_Dist_Qty__c;
                output[quoteLine.SBQQ__RequiredBy__c][distType].ZVP_Print_Quantity__c += quoteLine.ZVP_Print_Quantity__c;

            }
            // ensure that we always have NTA selections as an array
            output[quoteLine.SBQQ__RequiredBy__c][distType].Job_NTA_Selections__r = output[quoteLine.SBQQ__RequiredBy__c][distType].Job_NTA_Selections__r || [];


            return output;
        }, {}));
        utils.log('quoteLineData', quoteLineData);
        return quoteLineData;
    },

    /**
     * Convert the subscriptionData produced from createSubscriptionData() into the UI format
     *
     * @param subscriptions
     * @param sObjectName
     * @param recordId
     * @param isClassicUi
     * @returns {*}
     */


    prepareDataFromSubscriptions: function(subscriptions, sObjectName, recordId, isClassicUi) {
        var _self = this;
        return _self.sortDistByStartDate(subscriptions.reduce(function(output, currData) {
            var data = {
                subscriptionRecord: currData.parent,
                name: (currData.dealname == undefined ? currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c:  currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c + ' ' + currData.dealname ),
               // name: (currData.dealname == undefined ? currData.parent.SBQQ__QuoteLine__r.SBQQ__Number__c + '.' + currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c:  currData.parent.SBQQ__QuoteLine__r.SBQQ__Number__c + '.' + currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c + ' ' + currData.dealname ),
               // name: (currData.parent.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c == undefined ? currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c: currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductCode__c + ' ' + currData.parent.SBQQ__QuoteLine__r.ZVP_QL_Deal_Name__c ),
               // name: currData.parent.SBQQ__QuoteLine__r.SBQQ__ProductName__c,
                startDate: currData.parent.SBQQ__QuoteLine__r.SBQQ__EffectiveStartDate__c,
                qty:  0, // set later
                selectedDistQty: 0,
                Multclient:currData.parent.SBQQ__QuoteLine__r.ZVP_Multclient__c,
                distLines: [],
            };
            data.link = '';
            if(isClassicUi) {
                data.link += '/apex/CPQ_NTAWrapper?'; // visualforce page that wraps lightning component
            } else {
                data.link += '/one/one.app#/n/Distribution_Selection?';
            }

            data.link += 'c__quoteId=' + currData.parent.SBQQ__QuoteLine__r.SBQQ__Quote__c;
            data.link += '&c__quoteLineId=' + currData.parent.SBQQ__QuoteLine__c;
            data.link += '&c__salesLineHeaderId=' + currData.parent.ZVP_Sales_Line_Header__c;
            data.link += '&c__sObjectName=' + sObjectName;
            data.link += '&c__recordId=' + recordId;
            data.link += '&c__selectionType=' + utils.CONSTANTS.TYPE.UPDATE;
            data.link += '&c__isClassicUi=' + isClassicUi;

            if(currData.local) {
                var selectedDistQty = currData.local.Job_NTA_Selections__r.reduce(function(acc, curr) { return acc + curr.ZVP_Print_Quantity__c }, 0);
                data.selectedDistQty += selectedDistQty;

                data.distLines.push({
                    name: 'Local',
                    startDate: currData.local.SBQQ__LatestQuoteLine__r.SBQQ__EffectiveStartDate__c,
                    qty: currData.local.SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c,
                    selectedDistQty: selectedDistQty,
                    selectedDistQtyClass: _self.getDistCSSClass(currData.local.SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c, selectedDistQty),
                    ntaSelections: currData.local.Job_NTA_Selections__r,
                });
            }
            if(currData.outbound) {
                var selectedDistQty = currData.outbound.Job_NTA_Selections__r.reduce(function(acc, curr) { return acc + curr.ZVP_Print_Quantity__c }, 0);
                data.selectedDistQty += selectedDistQty;

                data.distLines.push({
                    name: (currData.outbound.SBQQ__LatestQuoteLine__r.SBQQ__ProductCode__c.startsWith('CL-') ) ? currData.outbound.SBQQ__LatestQuoteLine__r.SBQQ__ProductName__c : 'Outbound'   ,
                    startDate: currData.outbound.SBQQ__LatestQuoteLine__r.SBQQ__EffectiveStartDate__c,
                    qty: currData.outbound.SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c,
                    selectedDistQty: selectedDistQty,
                    selectedDistQtyClass: _self.getDistCSSClass(currData.outbound.SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c, selectedDistQty),
                    ntaSelections: currData.outbound.Job_NTA_Selections__r,
                });
            }

            if(currData.bulk) {
                data.distLines.push({
                    name: 'Bulk',
                    startDate: currData.bulk.SBQQ__LatestQuoteLine__r.SBQQ__EffectiveStartDate__c,
                    qty: currData.bulk.SBQQ__LatestQuoteLine__r.ZVP_Print_Quantity__c,
                    selectedDistQty: selectedDistQty,
                    // selectedDistQtyClass: _self.getDistCSSClass(currData.outbound.ZVP_Print_Quantity__c, currData.outbound.ZVP_Print_Dist_Qty__c),
                    // ntaSelections: currData.outbound.Job_NTA_Selections__r,
                });
            }

            data.qty = data.distLines.reduce(function(acc, curr) { return acc + curr.qty; }, 0);
            data.selectedDistQtyClass = _self.getDistCSSClass(data.qty, data.selectedDistQty);
            if ( data.qty > 0)
                output.push(data);
            return output;
        }, []));
    },


    /**
     * Convert the quote lines produced from createQuoteLineData() into the UI format
     *
     * @param subscriptions
     * @param sObjectName
     * @param recordId
     * @param isClassicUi
     * @returns {*}
     */
    prepareDataFromQuoteLines: function(component,quoteLineData, sObjectName, recordId, isClassicUi) {
        var _self = this;
        return quoteLineData.reduce(function(output, currData) {
            var data = {
                record: currData.parent,
                name: (currData.parent.ZVP_QL_Deal_Name__c == undefined ? currData.parent.SBQQ__Number__c + ':' + currData.parent.SBQQ__ProductCode__c: currData.parent.SBQQ__Number__c + ':' + currData.parent.SBQQ__ProductCode__c + ' ' + currData.parent.ZVP_QL_Deal_Name__c ),
                //name: currData.parent.SBQQ__ProductName__c,
                startDate: currData.parent.SBQQ__EffectiveStartDate__c,
                qty:  currData.parent.ZVP_Print_Quantity__c,
                selectedDistQty: currData.parent.ZVP_Print_Dist_Qty__c,
                distreview_required: currData.parent.ZVP_Dist_Review_Required__c,
                Multclient:currData.parent.ZVP_Multclient__c,
                distLines: [], // distribution quote lines (local or outbound)
            };
            component.set('v.qleURL', currData.parent.SBQQ__Quote__r.ZVP_URL_to_QLE__c);
            
            data.link = '';
            if(isClassicUi) {
                data.link += '/apex/CPQ_NTAWrapper?';
                
            } else {
                data.link += '/one/one.app#/n/Distribution_Selection?';
            }

            data.link += 'c__quoteId=' + currData.parent.SBQQ__Quote__c;
            data.link += '&c__quoteLineId=' + currData.parent.Id;
            data.link += '&c__salesLineHeaderId=' + currData.parent.ZVP_Sales_Line_Header__c;
            data.link += '&c__sObjectName=' + sObjectName;
            data.link += '&c__recordId=' + recordId;
            data.link += '&c__selectionType=' + utils.CONSTANTS.TYPE.QUOTE;
            data.link += '&c__isClassicUi=' + isClassicUi;

            if(currData.local) {


                data.distLines.push({
                    name: 'Local',
                    startDate: currData.local.SBQQ__EffectiveStartDate__c,
                    qty: currData.local.ZVP_Print_Quantity__c,
                    selectedDistQty: currData.local.ZVP_Print_Dist_Qty__c,
                    selectedDistQtyClass: _self.getDistCSSClass(currData.local.ZVP_Print_Quantity__c, currData.local.ZVP_Print_Dist_Qty__c),
                    ntaSelections: currData.local.Job_NTA_Selections__r,
                });
            }
            if(currData.outbound) {

                data.distLines.push({
                    name: (currData.outbound.SBQQ__ProductCode__c.startsWith('CL-') ) ? currData.outbound.SBQQ__ProductName__c : 'Outbound'   ,
                    startDate: currData.outbound.SBQQ__EffectiveStartDate__c,
                    qty: currData.outbound.ZVP_Print_Quantity__c,
                    selectedDistQty: currData.outbound.ZVP_Print_Dist_Qty__c,
                    selectedDistQtyClass: _self.getDistCSSClass(currData.outbound.ZVP_Print_Quantity__c, currData.outbound.ZVP_Print_Dist_Qty__c),
                    ntaSelections: currData.outbound.Job_NTA_Selections__r,
                });
            }

            if(currData.bulk) {
                data.distLines.push({
                    name: 'Bulk',
                    startDate: currData.bulk.SBQQ__EffectiveStartDate__c,
                    qty: currData.bulk.ZVP_Print_Quantity__c,
                    selectedDistQty: currData.bulk.ZVP_Print_Dist_Qty__c
                    // selectedDistQtyClass: _self.getDistCSSClass(currData.outbound.ZVP_Print_Quantity__c, currData.outbound.ZVP_Print_Dist_Qty__c),
                    // ntaSelections: currData.outbound.Job_NTA_Selections__r,
                });
            }


            data.selectedDistQtyClass = _self.getDistCSSClass(data.qty, data.selectedDistQty);


            output.push(data);
            return output;
        }, []);
    },


    getDistCSSClass: function(printQuantity, selectedQuantity) {
        if(selectedQuantity < printQuantity) {
            return utils.CONSTANTS.QTY.UNDER;
        } else if (selectedQuantity > printQuantity) {
            return utils.CONSTANTS.QTY.OVER;
        }
        return utils.CONSTANTS.QTY.MATCH;
    },

    sortDistByStartDate: function(ntaDist) {
        return ntaDist.sort(function(a, b) {
            var aStart = moment(a.startDate);
            var bStart = moment(b.startDate);
            if(aStart.isBefore(bStart)) { return -1; }
            if(aStart.isAfter(bStart)) { return 1; }
            return 0;
        });
    },

})