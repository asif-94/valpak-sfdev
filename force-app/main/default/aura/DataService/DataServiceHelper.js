/**
 * Created by aturner.
 */
({

  initLog: function(component) {
    if (utils) {
      console.log("INIT LOG SERVICE");
      this
        .callApex(component, { name: "getNtaDistCustomSettings" })
        .then(function(distCustomSettings) {
          utils.SHOW_LOG =
            distCustomSettings.ZVP_NTA_Distribution_Debug_Logging__c;
          utils.logInit();
        })
        .catch(function(err) {});
    }
  },


  /**
   * Type Information for options
   * Options = {
   *  name: string, // method name
   *  params?: object, // parameters to pass to api
   *  altNamespace?: string, // namespace to use for action, defaults to "c"
   *  isStorable?: boolean, // if action should be specified as storable
   * }
   */
  /**
   * @param {Options} options
   * @param {Object?} callback optional - pass in if a callback should be used instead of a promise - recommended with setStorable=true
   */
  callApex: function(component, options, callback) {
    return new Promise(
      $A.getCallback(function(resolve, reject) {
        // Validate input
        if (!options || !options.name) {
          if (typeof callback === "function") {
            callback(new Error("Options must include the method name"));
          } else {
            reject(new Error("Options must include the method name"));
          }
        }

        var methodName = `${options.altNamespace || "c"}.${options.name}`;

        var action = component.get(methodName);

        if (options.params) {
          action.setParams(options.params);
        }

        if (options.setStorable) {
          action.setStorable();
        }

        /**
         * Invoke server side method
         */
        action.setCallback(this, function(results) {
          if (results.getState() === "SUCCESS") {
            if (utils && typeof utils === "function") {
              utils.log(methodName, "SUCCESS", results.getReturnValue());
            }
            if (typeof callback === "function") {
              callback(null, results.getReturnValue());
            } else {
              resolve(results.getReturnValue());
            }
          } else if (results.getState() === "INCOMPLETE") {
              if (utils && typeof utils === "function") {
                 utils.log(methodName, "INCOMPLETE");
              }
            if (typeof callback === "function") {
              callback({error: 'The Salesforce server could not be reached, please check your internet connection.'});
            } else {
              reject({error: 'The Salesforce server could not be reached, please check your internet connection.'});
            }
          } else if (results.getState() === "ERROR") {
            if (utils && typeof utils === "function") {
              utils.log(methodName, "ERROR", results.getError());
            }

            var errors = results.getError();
            if (errors) {
                var messages = [];
                errors.forEach(function(err) {
                    err.pageErrors.forEach(function(pageErr) {
                        messages.push(pageErr.message);
                    });
                    if(err.fieldErrors) {
                        for(var fieldError in err.fieldErrors) {
                            var currFieldErr = err.fieldErrors[fieldError];
                            currFieldErr.forEach(function(fieldErr) {
                                messages.push(fieldErr.message);
                            });
                        }
                    }
                    if(err.message) {
                        messages.push(err.message)
                    }
                });
            } else {
                messages.push('An unexpected error has occurred, please contact an administrator');
            }

            // de-duplicate keys in the case where many records had the same error message on a field
            messages = Object.keys(messages.reduce(function(acc, curr) {
                acc[curr] = curr;
                return acc;
            }, {}));

            if (utils && typeof utils === "function") {
                utils.log(methodName, "ERROR MESSAGE", messages);
            }

            if (typeof callback === "function") {
              callback({message: messages.join('\n')});
            } else {
              reject({message: messages.join('\n')});
            }
          }
        });

        $A.enqueueAction(action);
      })
    );
  },

});