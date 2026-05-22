/**
 * Created by austinturner on 2/26/18.
 */
({
    doInit: function(component, event, helper) {

        var tableData = helper.buildMarketTableData(component.get('v.markets'));




        helper.initializeSelected(tableData, component.get('v.selectedNTAs'), true);

        utils.log('tableData', tableData);
        tableData = helper.updateDisabledJobs(component.get('v.mailingPeriods'), tableData,
                                            component.get('v.earliestSelectedJob'), 
                                            component.get('v.latestSelectedJob')
                                            );
        component.set('v.tableData', tableData);
        component.set('v.visibleTableData', tableData);
        component.set('v.selectedNtaData', helper.buildSelectedNtaData(tableData));
        component.set('v.showInitMessage', !helper.tableDataIsValid(tableData));

        if(_.isString(component.get('v.initStartDate'))) {
            component.set('v.mailFromFilter', component.get('v.initStartDate'));
            helper.applyFilters(component, true);
        }

        // Init debounce for filter
        var onFilterDebounce = function(component, event, helper) {
            helper.applyFilters(component);
        };
        window.onFilterDebounce = _.debounce(onFilterDebounce, 300, { leading: true, maxWait: 500 });

        // todo: expand the first item in the list

    },

    onSelectedNtasChanged: function(component, event, helper) {
        utils.log('onSelectedNtasChanged()');
        var skipNextSelectedNTAsEvent = component.get('v.skipNextSelectedNTAsEvent');
        if(skipNextSelectedNTAsEvent) {
            component.set('v.skipNextSelectedNTAsEvent', false);
            utils.log('Skipping onSelectedNtasChanged()');
            return;
        }

        var tableData = component.get('v.tableData');
         helper.initializeSelected(tableData, component.get('v.selectedNTAs'), true);
        // tableData = helper.updateDisabledJobs(component.get('v.mailingPeriods'), tableData, component.get('v.earliestSelectedJob'), component.get('v.latestSelectedJob'));
        component.set('v.tableData', tableData);
        component.set('v.selectedNtaData', helper.buildSelectedNtaData(tableData));
        helper.applyFilters(component);
        // component.set('v.visibleTableData', tableData); // should be set in applyFilters
    },

    onMarketChanged: function(component, event, helper) {
        utils.log('onMarketChanged()');
        var tableData = helper.buildMarketTableData(event.getParam('value'));
        helper.initializeSelected(tableData, component.get('v.selectedNTAs'), true);

        tableData = helper.updateDisabledJobs(component.get('v.mailingPeriods'), tableData, component.get('v.earliestSelectedJob'), component.get('v.latestSelectedJob'));

        utils.log('tableData', tableData);
        component.set('v.tableData', tableData);
        component.set('v.visibleTableData', tableData);
        component.set('v.selectedNtaData', helper.buildSelectedNtaData(tableData));
        
        component.set('v.showNoJobsErrorMsg', !helper.tableDataIsValid(tableData));
        utils.log('show Jobs Message:' , component.get('v.showNoJobsErrorMsg'));
        component.set('v.showInitMessage', false);
        helper.applyFilters(component, true);
    },

    onEarliestSelectedJob: function(component, event, helper) {
        utils.log('onEarliestSelectedJob()');
        var earliestSelectedJob = event.getParam('value');
        var latestSelectedJob = component.get('v.latestSelectedJob');
        var prevEarliestSelectedJob = component.get('v.prevEarliestSelectedJob');
        var prevLatestSelectedJob = component.get('v.prevLatestSelectedJob');

        // make sure we only run changes if market actually changes
        if(earliestSelectedJob && earliestSelectedJob.Id === prevEarliestSelectedJob) {
            utils.log('Job didn\'t change, skipping update of disabled jobs');
            return;
        }

        component.set('v.prevEarliestSelectedJob', earliestSelectedJob ? earliestSelectedJob.Id : null);
        component.set('v.prevLatestSelectedJob', latestSelectedJob ? latestSelectedJob.Id : latestSelectedJob); // ensure that if earliest and newest change, we don't need to calculate twice


        // Disable anything not within 4 cycles
        var tableData = helper.updateDisabledJobs(component.get('v.mailingPeriods'), component.get('v.tableData'), earliestSelectedJob, latestSelectedJob);
        component.set('v.tableData', tableData);
        helper.applyFilters(component);
    },

    onLatestSelectedJob: function(component, event, helper) {
        utils.log('onLatestSelectedJob()');
        var latestSelectedJob = event.getParam('value');
        var earliestSelectedJob = component.get('v.earliestSelectedJob');
        var prevEarliestSelectedJob = component.get('v.prevEarliestSelectedJob');
        var prevLatestSelectedJob = component.get('v.prevLatestSelectedJob');

        // make sure we only run changes if market actually changes
        if(latestSelectedJob && latestSelectedJob.Id === prevLatestSelectedJob) {
            utils.log('Job didn\'t change, skipping update of disabled jobs');
            return;
        }
        component.set('v.prevLatestSelectedJob', latestSelectedJob ? latestSelectedJob.Id : null);
        component.set('v.prevEarliestSelectedJob', earliestSelectedJob ? earliestSelectedJob.Id : earliestSelectedJob); // ensure that if earliest and newest change, we don't need to calculate twice

        // Disable anything not within 4 cycles
        var tableData = helper.updateDisabledJobs(component.get('v.mailingPeriods'), component.get('v.tableData'), earliestSelectedJob, latestSelectedJob);

        component.set('v.tableData', tableData);
        helper.applyFilters(component);
    },

    onToggleExpand: function(component, event, helper) {
        utils.log(event);
        var recordId = helper.getEventProp(event, 'name');
        utils.log('toggle expand id', recordId);
        var tableData = helper.updateExpanded(component.get('v.tableData'), recordId);
        utils.log('tableData after toggle expand', tableData);
        component.set('v.tableData', tableData);

        helper.applyFilters(component); // ensure that visible data is updated
    },

    onSelectionChange: function(component, event, helper) {
        var recordId = helper.getEventProp(event, 'name');
        component.set('v.skipNextSelectedNTAsEvent', true);
        
        var bundleAccountId = component.get('v.bundleAccountId');
 
        utils.log('bundleAccountId', bundleAccountId);

        var tableData = helper.updateSelected(component, helper,
                                    component.get('v.tableData'), recordId, 
                                    component.get('v.isMultiClient'),
                                    bundleAccountId);

        utils.log('tableData after selection', tableData);
        component.set('v.tableData', tableData);
        component.set('v.selectedNtaData', helper.buildSelectedNtaData(tableData));

       helper.applyFilters(component); // ensure that visible data is updated

       helper.fireQuantityChangeEvent(component, tableData);
    },

    onDoubleInsertChange: function(component, event, helper) {
        var tableData = component.get('v.tableData');
        // use setTimeout to ensure this processes in the next cpu cycle
        setTimeout(function() {
            helper.fireQuantityChangeEvent(component, tableData, true);
        })
    },

    onNtaOwnershipChange: function(component, event, helper) {
        var tableData = component.get('v.tableData');
        // use setTimeout to ensure this processes in the next cpu cycle
        setTimeout(function() {
            helper.fireQuantityChangeEvent(component, tableData, false, true);
        })
    },

    removeOutboundMarket: function(component, event, helper) {
        var params = event.getParams();
        utils.log('removeOutboundMarket', params);
        var marketId = params.marketId;

        var tableData = component.get('v.tableData');

        tableData = helper.removeSelectedMarket(tableData, marketId);

        component.set('v.selectedNtaData', helper.buildSelectedNtaData(tableData));
        component.set('v.tableData', tableData);

        helper.fireQuantityChangeEvent(component, tableData);
    },

    onFilterChange: function(component, event, helper) {

        var params = event.getParams();
        utils.log('onFilterChange', params);

        component.set('v.jobNtaFilter', event.getParam('jobNtaFilter'));
        component.set('v.mailFromFilter', event.getParam('mailFromFilter'));
        component.set('v.mailToFilter', event.getParam('mailToFilter'));
        component.set('v.showSelected', event.getParam('showSelected'));

        // if show selected and outbound - we need to show all markets (fire event)
        if(component.get('v.showSelected') && component.get('v.type') === 'outbound') {
            $A.get("e.c:CPQ_EV_NTAShowAllOutbound").fire();
        }

        window.onFilterDebounce(component, event, helper);
    },
    changejobNtaEntry: function(component, event, helper) {

      //  setTimeout(function() {
            helper.applyjobNtaEntry(component);
       // }, 300)

    },


})