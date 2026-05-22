/**
 * Created by aturner on 2019-04-03.
 */
({
    callApex: function(component, methodName, params) {
        var _self = this;
        return new Promise($A.getCallback(function(resolve, reject) {
            var action = component.get(methodName);

            if (params) {
                action.setParams(params);
            }

            action.setCallback(_self, function(results) {
                utils.log(methodName + ' results', results);
                if (results.getState() === 'SUCCESS') {
                    utils.log('results:', results.getReturnValue());
                    resolve(results.getReturnValue());
                } else if (results.getState() === 'ERROR') {
                    utils.log('getQuoteLines() ERROR', results.getError());
                    $A.log('Errors', results.getError());
                    reject(results.getError());
                }
            });
            $A.enqueueAction(action);
        }));
    },

    buildHistoryData: function(staffDetailHistory) {
        // List of fields to ignore
        var blacklist = ['ZVP_Previous_Commission_Type__c', 'ZVP_New_Commission_Type__c'];
        // Functions that can be used for any previous key that will change the label or values displayed
        var transformFns = {
            ZVP_Previous_UserStaff__c: {
                label: 'Staff',
                prevValueFn: function(record) {
                    return record.ZVP_Previous_UserStaff__r.ZVP_User_Staff_Name__c;
                },
                newValueFn: function(record) {
                    return record.ZVP_New_UserStaff__r.ZVP_User_Staff_Name__c;
                }
            },
            ZVP_New_UserStaff__c: {
                label: 'Staff',
                newValueFn: function(record) {
                    return record.ZVP_New_UserStaff__r.ZVP_User_Staff_Name__c;
                }
            },
        };
        var fieldLabelRegex = /ZVP_|__c|previous_|new_|/ig;
        /**
         * Transform all history records to a format more easily used on the UI
         * Actions are the list of changes made on the record and include:
         */
        return staffDetailHistory.map(function(currItem) {
            var output = {
                date: currItem.CreatedDate,
                user: currItem.CreatedBy.Name,
                type: currItem.ZVP_Type__c,
                actions: []
            };
            /** Get list of items that changed - based on type, different action may be taken */

            if (output.type === 'Add') {

                // DELETES - Ignores fields with falsy values
                output.actions = Object.keys(currItem).filter(function(key) {
                    return key.startsWith('ZVP_New_') && key.endsWith('__c') && currItem[key] && !blacklist.includes(key);
                }).map(function(key) {
                    var label = key.replace(fieldLabelRegex, '').replace('_', ' ');
                    return {
                        field: transformFns[key] && transformFns[key].label ? transformFns[key].label : label,
                        newValue: transformFns[key] ? transformFns[key].newValueFn(currItem) : currItem[key]
                    };
                });

            } else if (output.type === 'Delete') {

                // DELETES - Ignores fields with falsy values
                output.actions = Object.keys(currItem).filter(function(key) {
                    return key.startsWith('ZVP_Previous_') && key.endsWith('__c') && currItem[key] && !blacklist.includes(key);
                }).map(function(key) {
                    var label = key.replace(fieldLabelRegex, '').replace('_', ' ');
                    return {
                        field: transformFns[key] && transformFns[key].label ? transformFns[key].label : label,
                        prevValue: transformFns[key] ? transformFns[key].prevValueFn(currItem) : currItem[key]
                    };
                });

            } else {

                // UPDATES - only works with ZVP_Previous values and derives the "New" counterpart field
                output.actions = Object.keys(currItem).filter(function(key) {
                    if (key.startsWith('ZVP_Previous_') && key.endsWith('__c') && !blacklist.includes(key)) {
                        var newKey = key.replace('Previous', 'New');
                        return currItem.hasOwnProperty(newKey) && currItem[newKey] !== currItem[key];
                    }
                    return false;
                }).map(function(key) {

                    var label = key.replace(fieldLabelRegex, '').replace('_', ' ');
                    var newKey = key.replace('Previous', 'New');

                    return {
                        field: transformFns[key] && transformFns[key].label ? transformFns[key].label : label,
                        prevValue: (transformFns[key] ? transformFns[key].prevValueFn(currItem) : currItem[key]) || 'blank',
                        newValue: (transformFns[key] ? transformFns[key].newValueFn(currItem) : currItem[newKey]) || 'blank',
                    };
                });
            }

            return output;
        }).filter(function(data) {
            return data.type !== 'Update' || data.actions.length > 0;
        });
    }
});