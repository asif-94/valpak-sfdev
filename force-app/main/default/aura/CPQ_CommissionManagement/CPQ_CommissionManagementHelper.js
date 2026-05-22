/**
 * Created by aturner on 2019-02-22.
 */
({
    callApex: function(component, methodName, params) {
        return new Promise($A.getCallback(function(resolve, reject) {
            var action = component.get(methodName);

            if (params) {
                action.setParams(params);
            }

            action.setCallback(this, function(results) {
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

    initializeData: function(component) {
        var recordId = component.get('v.recordId');
        var sObjectName = component.get('v.sObjectName');
        var _self = this;
        if (sObjectName === 'SBQQ__Quote__c' || sObjectName === 'Contract') {
            _self.queryData(component, sObjectName, recordId)
                .then(function(commissionModels) {

                    commissionModels.forEach(function(commissionModel) {
                        // Remove lookup field that contains a subquery, because this will fail JSON de-serialization on save
                        commissionModel.lines.forEach(function(line) {
                            delete line.staffSalesHeader.Staff_Sales_Details__r;

                            if (line.quoteLine) {
                                delete line.quoteLine.ZVP_Staff_Sales_Header__r;
                            }
                            if (_.isArray(line.subscriptions) && line.subscriptions.length > 0) {
                                line.subscriptions.forEach(function(obj) {
                                    delete obj.ZVP_Staff_Sales_Header__r;
                                });
                            }
                            if (_.isArray(line.assets) && line.assets.length > 0) {
                                line.assets.forEach(function(obj) {
                                    delete obj.ZVP_Staff_Sales_Header__r;
                                });
                            }
                        });
                        commissionModel.unifiedDetailLines = _self.checkIfUnifiedDetailLines(commissionModel);
                    });

                    component.set('v.commissionModels', commissionModels);
                    component.set('v.commissionModelsBackup', JSON.parse(JSON.stringify(commissionModels)));
                    component.set('v.loading', false);
                })
                .catch(function(err) {
                    component.set('v.loading', false);
                    component.set('v.errorMessage', 'There was an error obtaining the staff records. Please contact a Valpak Administrator.');
                    utils.log(err);
                });


            _self.callApex(component, 'c.getUserStaffs', { recordId: recordId, sObjectName: sObjectName })
                .then(function(userStaffs) {
                    var userStaffOptions = userStaffs.map(function(staff) {
                        return {
                            name: staff.Id,
                            label: staff.ZVP_User_Staff_Name__c,
                            record: staff,
                            class: staff.ZVP_Termination_Date__c ? 'inactive-user' : ''
                        };
                    });

                    utils.log('userStaffOptions', userStaffOptions);

                    component.set('v.userStaffOptions', userStaffOptions);
                    component.set('v.userStaffs', userStaffs);
                })
                .catch(function(err) {
                    // TODO: figure out how to handle this
                    utils.log(err);
                });
        } else {
            component.set('v.loading', false);
            component.set('v.errorMessage', 'This component was used on an invalid Object.');
        }
    },

    queryData: function(component, sObjectName, recordId) {
        var _self = this;
        return new Promise($A.getCallback(function(resolve, reject) {
            if (!component || !sObjectName || !recordId) {
                return reject(new Error('The required parameters were not included with the request.'));
            }
            _self.callApex(component, 'c.getCommissionsModels', { recordId: recordId, sObjectName: sObjectName })
                .then(function(commissionModels) {
                    resolve(commissionModels);
                })
                .catch(function(err) {
                    reject(err);
                });
        }));
    },

    /**
     * Compare all detail records across all versions of the products
     * if they all match the first entry, they are considered the same
     * Fields from Apex are ignored: commissionsModelRow.fieldsToIgnoreInDetailComparison
     * @param commissionsModelRow
     * @returns {boolean}
     */
    checkIfUnifiedDetailLines: function(commissionsModelRow) {
        var _self = this;

        // If only one row, then they are unified
        if (commissionsModelRow.lines.length <= 1) {
            return true;
        }
        var firstMonth = commissionsModelRow.lines[0];
        var unified = true;

        // Compare each detail (assumption that they are in exactly the same order
        // NOTE: Start iteration at 2nd item in list
        for (var i = 1; i < commissionsModelRow.lines.length; i++) {
            if (!unified) {
                break;
            }
            // Ensure that details have same length
            if (firstMonth.details.length !== commissionsModelRow.lines[i].details.length) {
                unified = false;
            } else {
                var allMatch = firstMonth.details.every(function(firstRowDetail, k) {
                    return utils.compareObjects(firstRowDetail, commissionsModelRow.lines[i].details[k], firstMonth.fieldsToIgnoreInDetailComparison);
                });
                if (!allMatch) {
                    unified = false;
                }
            }
        }

        return unified;
    },


    validateSave: function(commissionModels) {
        var hasError = false;
        commissionModels.forEach(function(model) {
            model.saveError = false;
            model.lines.forEach(function(line) {
                line.saveError = false;
                line.saveErrorMessages = [];
                if (line.invalidRespPercentage) {
                    hasError = true;
                    model.saveError = true;
                    line.saveError = true;
                    line.saveErrorMessages.push('The responsibility percentages must add up to 100%.');
                }
                if (line.allowDateAdjustments) {
                    var dateSegmentError = false;
                    line.dateSelectOptions.filter(function(dateOption) {
                        return dateOption.key > -1;
                    }).forEach(function(dateOption) {
                        if (dateOption.responsibilityPercent !== 100) {
                            dateSegmentError = true;
                            hasError = true;
                            model.saveError = true;
                            line.saveError = true;
                            line.saveErrorMessages.push('The responsibility percentage for ' + dateOption.startLabel + ' - ' + dateOption.endLabel + ' is ' + dateOption.responsibilityPercent + '%.');
                        }
                    });
                    if (dateSegmentError) {
                        line.saveErrorMessages.push('All date ranges must have 100% responsibility.');
                    }
                }
                line.details.forEach(function(detail) {
                    if ( detail.overridePercent == ''){
                        detail.overridePercent = undefined;     // Clear the Value as Not Defined   
                    }
                    if (!detail.staffId) {
                        hasError = true;
                        model.saveError = true;
                        line.saveError = true;
                        // ensure the error message is only shown once even if multiple detail lines
                        line.saveErrorMessages = _.union(line.saveErrorMessages, ['A staff member must be selected for all lines.']);
                    }
                    if (detail.selectedStartDate === 'INVALID' || detail.selectedEndDate === 'INVALID') {
                        hasError = true;
                        model.saveError = true;
                        line.saveError = true;
                        // ensure the error message is only shown once even if multiple detail lines
                        line.saveErrorMessages = _.union(line.saveErrorMessages, ['Valid start/end dates must be selected.']);
                    }
                    if ( ! (detail.overridePercent == undefined || detail.overridePercent == '')  &&
                            (detail.Notes == undefined || detail.Notes == '' )  ){
                        hasError = true;
                        model.saveError = true;
                        line.saveError = true;
                        line.saveErrorMessages = _.union(line.saveErrorMessages, ['Notes Required for Override Changes']);
                    }
                });
                line.saveErrorMessagesStr = line.saveErrorMessages.join('\n');
            });
        });
        return hasError;
    } 

});