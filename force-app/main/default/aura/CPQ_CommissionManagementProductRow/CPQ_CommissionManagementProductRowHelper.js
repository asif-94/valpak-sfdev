/**
 * Created by austin.turner on 2019-03-01.
 */
({
    // This was duplicated - commenting to confirm it does not break anything, should be deleted
    // validateRespPercentageAmounts: function(commissionsLineRow) {
    //
    //     var aggregateRespPercentage = commissionsLineRow.details.filter(function(detail) {
    //         return !detail.supplementalStaff;
    //     })
    //         .reduce(function(aggregate, detail) {
    //             var respPercent = (detail.responsibilityPercent ? Number(detail.responsibilityPercent) || 0 : 0);
    //             if (respPercent < 0) {
    //                 detail.responsibilityPercent = '0';
    //                 respPercent = 0;
    //             } else if (respPercent > 100) {
    //                 detail.responsibilityPercent = '100';
    //                 respPercent = 100;
    //             }
    //             detail.responsibilityPercent = respPercent.toString();
    //             return aggregate + respPercent;
    //         }, 0);
    //     commissionsLineRow.invalidRespPercentage = aggregateRespPercentage !== 100;
    // },

    copyToRemaining: function(commissionsModelRow, startIdx) {
        utils.log('copyToRemaining()', event);
        var _self = this;
        // Serialize to allow deep copy - we save some CPU by only doing this once and parsing multiple times
        var currLinesJsonStr = JSON.stringify(commissionsModelRow.lines[startIdx].details);

        for (var i = startIdx + 1; i < commissionsModelRow.lines.length; i++) {
            var currLine = commissionsModelRow.lines[i];
            var oldDetails = currLine.details;

            // Cloning has a preference to update existing detail records in the same index location
            // If new detail rows are added, then they are set as new lines
            // If detail rows are removed, the id's are flagged for deletion
            currLine.details = JSON.parse(currLinesJsonStr).map(function(detail, detailIdx) {
                var oldDetail = currLine.details[detailIdx];

                if (oldDetail && oldDetail.staffSalesDetail && oldDetail.staffSalesDetail.Id) {
                    try {
                        detail.key = '' + oldDetail.key;

                        // Clone the staffSalesDetail, but ensure the Id, Name, and SSH are retained from original SSD record
                        detail.staffSalesDetail = _.assign({}, currLine.details[detailIdx].staffSalesDetail, {
                            Id: oldDetail.staffSalesDetail.Id,
                            Name: oldDetail.staffSalesDetail.Name,
                            ZVP_Staff_Sales_Header__c: oldDetail.staffSalesDetail.ZVP_Staff_Sales_Header__c
                        });
                    } catch (ex) {
                        utils.log('Error cloning SSD record - creating new one', ex);
                        detail.key = '' + currLine.nextDetailKey;
                        detail.staffSalesDetail = null;
                        currLine.nextDetailKey++;
                    }
                } else {
                    detail.key = '' + currLine.nextDetailKey;
                    detail.staffSalesDetail = null;
                    currLine.nextDetailKey++;
                }

                return detail;
            });
            _self.validateRespPercentageAmounts(currLine);
            if (oldDetails.length > currLine.details.length) {
                // Check for detail lines that need to be deleted
                currLine.detailIdsToDelete = _.union(
                    currLine.detailIdsToDelete,
                    oldDetails
                        .slice(oldDetails.length - 1)
                        .filter(function(oldDetail) {
                            return oldDetail.staffSalesDetail && oldDetail.staffSalesDetail.Id;
                        })
                        .map(function(oldDetail) {
                            return oldDetail.staffSalesDetail.Id;
                        })
                );
            }
        }

        utils.log('commissionsModelRow after copy', commissionsModelRow);
        // If cloned from first position, we know everything is unified
        if (startIdx == 0) {
            commissionsModelRow.unifiedDetailLines = true;
        }
        return commissionsModelRow;

    },

    /**
     * Compare all detail lines to see if they match the original value
     * First, if the length was modified we know data changed
     * Then, if a row is marked for deletion, we know the line was changed
     * Finally, compare attributes for differences
     *
     * @param commissionsModelRow
     * @returns {boolean}
     */
    checkIfDirty: function(commissionsModelRow, commissionsLineRow) {
        var _self = this;
        var anyDirty = false;
        commissionsLineRow.details.forEach(function(detail) {
            var originalRow = commissionsLineRow.originalDetailsByKey[detail.key];
            if (!originalRow) {
                anyDirty = true;
                detail.isDirty = true;
            } else if (detail.flaggedForDelete) {
                anyDirty = true;
                detail.isDirty = true;
            } else {
                detail.isDirty = !utils.compareObjects(detail, originalRow, commissionsLineRow.fieldsToIgnoreInIsDirtyComparison);
                if (detail.isDirty) {
                    anyDirty = true;
                }
            }
        });
        if (!anyDirty) {
            // If no other dirty checks failed, ensure that no detail records were deleted
            if (Object.keys(commissionsLineRow.originalDetailsByKey).length !== commissionsLineRow.details.length) {
                return true;
            } else if (commissionsLineRow.detailIdsToDelete.length > 0) {
                return true;
            }
        }
        return anyDirty;
    },

    /**
     * Check all detail lines to see if the percentage is valid
     * commissionsLineRow.invalidRespPercentage is updated if the data was modified
     *
     * @param commissionsLineRow
     * @returns {boolean} true if value changed, false if value did not changechanged
     */
    validateRespPercentageAmounts: function(commissionsLineRow) {
        var initialInvalidRespPercentage = commissionsLineRow.invalidRespPercentage;
        var valueChanged = false;
        var aggregateRespPercentage = 0;

        if (!commissionsLineRow.allowDateAdjustments) {
            // VALIDATE ALL DETAIL LINES
            utils.log('Validating resp % across all detail lines (line does not allow date adjustment)');
            aggregateRespPercentage = commissionsLineRow.details
                .filter(function(detail) {
                    return !detail.supplementalStaff;
                })
                .reduce(function(aggregate, detail) {
                    var respPercent = (detail.responsibilityPercent ? Number(detail.responsibilityPercent) || 0 : 0);
                   // var respPercent = (detail.responsibilityPercent ? detail.responsibilityPercent || 0 : 0);
                    if (respPercent < 0) {
                        detail.responsibilityPercent = '0';
                        respPercent = 0;
                    } else if (respPercent > 100) {
                        detail.responsibilityPercent = '100';
                        respPercent = 100;
                    }
                   // detail.responsibilityPercent = respPercent.toString();
                    return aggregate + respPercent;
                }, 0);
            utils.log('aggregateRespPercentage', aggregateRespPercentage);

            // For non-date lines, set validation at the line header level
            if (initialInvalidRespPercentage !== aggregateRespPercentage !== 100) {
                commissionsLineRow.invalidRespPercentage = aggregateRespPercentage !== 100;
                valueChanged = true;
            }

        } else {
            // VALIDATE 100% FOR EACH DATE SEGMENT
            utils.log('Validating resp % for each date segment');
            this.validateRespPercentageAmountsForDateSegments(commissionsLineRow);
        }

        return valueChanged;
    },

    validateRespPercentageAmountsForDateSegments: function(commissionsLineRow) {

        // group dateSelectOptions by value for easy lookup
        // Key is a number in order that is used to determine the range
        var finalKey = commissionsLineRow.dateSelectOptions[commissionsLineRow.dateSelectOptions.length - 1].key;
        var dateOptionsByValue = commissionsLineRow.dateSelectOptions.reduce(function(accumulator, dateOption) {
            dateOption.responsibilityPercent = 0; // reset accumulation of resp percentage
            accumulator[dateOption.value] = dateOption;
            return accumulator;
        }, {});

        commissionsLineRow.details
            .filter(function(detail) {
                return !detail.supplementalStaff;
            }).forEach(function(detail) {
        //var respPercent = (detail.responsibilityPercent ? Number(detail.responsibilityPercent) || 0 : 0);
            var respPercent = (detail.responsibilityPercent ? detail.responsibilityPercent || 0 : 0);
            var start = dateOptionsByValue[detail.selectedStartDate];
            var end = dateOptionsByValue[detail.selectedEndDate];
            detail.startDateIsSystem = start.key === 0;
            detail.endDateIsSystem = end.key === finalKey;
            if (start.key > end.key) {
                // ERROR! start should not be allowed to be before end - change users selection to be the same as the start
                detail.selectedEndDate = detail.selectedStartDate;
                end = start;
            }
            if (start.key === end.key) {
                // same segment
                start.responsibilityPercent += respPercent;
            } else if ((start.key + 1) === end.key) {
                // start and end are one segment apart
                start.responsibilityPercent += respPercent;
                end.responsibilityPercent += respPercent;
            } else {
                for (var i = start.key; i <= end.key; i++) {
                    // find the current key, then get the matching value from dateOptionsByValue
                    var currDateOption = commissionsLineRow.dateSelectOptions.find(function(dateSelection) {
                        return dateSelection.key === i;
                    });
                    currDateOption.responsibilityPercent += respPercent;
                }
            }
        });

        utils.log('dateOptionsByValue', dateOptionsByValue);

        // Set the invalidRespPercentage or each detail line
        commissionsLineRow.dateSelectOptions.forEach(function(dateOption) {
            /** For blank dates, set responsibility % to 0 no matter what is actually selected - this should always show as invalid */
            if(dateOption.key === -1) {
                dateOption.responsibilityPercent = 0;
            }
            utils.log('dateOption.responsibilityPercent', dateOption.value, dateOption.responsibilityPercent);
            commissionsLineRow.details
                .filter(function(detail) {
                    var startKey = dateOptionsByValue[detail.selectedStartDate].key;
                    var endKey = dateOptionsByValue[detail.selectedEndDate].key;
                    return dateOption.key >= startKey && dateOption.key <= endKey && !detail.supplementalStaff;
                }).forEach(function(detail) {
                detail.invalidRespPercentage = dateOption.responsibilityPercent !== 100;
                utils.log('detail', detail);
            });
        });

    },

    /**
     * Compare all detail lines to see if they match the original value
     * First, if the length was modified we know data changed
     * Then, if a row is marked for deletion, we know the line was changed
     * Finally, compare attributes for differences
     *
     * @param commissionsModelRow
     * @returns {boolean}
     */
    checkIfUnifiedDetailLines: function(commissionsModelRow) {
        var _self = this;
        // TODO:
        // This is not right - the variable here is the very header row
        // figure out if all detail lines match
        // We can allow the first detail line to be modified, but once expanded - if no longer unified, then
        // on collapse don't allow global editing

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
    }

});