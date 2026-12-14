

import ballerina/http;
import ballerina/sql;
import ballerinax/mssql;
import ballerinax/mssql.driver as _;

configurable string dbUser = ?;
configurable string dbPassword = ?;

final mssql:Client dbClient = check new(
    "localhost",
    dbUser,
    dbPassword,
    "CampusConnectDB",
    1433
);

type Opportunity record {|
    int id?;
    string title;
    string company;
    string category;
    string location;
|};

type ConnectionStatus record {
    int connection_status;
};

// STANDARD API ERROR RESPONSE
function createErrorResponse(
    int statusCode,
    string errorName,
    string message
) returns http:Response {

    http:Response response = new;
    response.statusCode = statusCode;

    response.setJsonPayload({
        "error": errorName,
        message: message,
        status: statusCode
    });

    return response;
}

@http:ServiceConfig {
    cors: {
        allowOrigins: ["http://localhost:8081"],
        allowMethods: ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
        allowHeaders: ["Content-Type", "Accept"],
        maxAge: 3600
    }
}
service /opportunities on new http:Listener(8080) {

    // UPDATE opportunity
    resource function put [int id](
        @http:Payload Opportunity updatedOpportunity
    ) returns json|http:Response|error {

        // Validate ID
        if id <= 0 {
            return createErrorResponse(
                400,
                "Bad Request",
                "Opportunity ID must be greater than zero."
            );
        }

        // Validate input fields
        if updatedOpportunity.title.trim().length() == 0 ||
            updatedOpportunity.company.trim().length() == 0 ||
            updatedOpportunity.category.trim().length() == 0 ||
            updatedOpportunity.location.trim().length() == 0 {

            return createErrorResponse(
                400,
                "Bad Request",
                "All opportunity fields are required."
            );
        }

        sql:ExecutionResult result = check dbClient->execute(
            `UPDATE Opportunities
             SET title = ${updatedOpportunity.title},
                 company = ${updatedOpportunity.company},
                 category = ${updatedOpportunity.category},
                 location = ${updatedOpportunity.location}
             WHERE id = ${id}`
        );

        if result.affectedRowCount is int && result.affectedRowCount > 0 {
            return {
                message: "Opportunity updated successfully!",
                id: id
            };
        }

        return createErrorResponse(
            404,
            "Not Found",
            "Opportunity not found."
        );
    }

    // DELETE opportunity
    resource function delete [int id]()
        returns json|http:Response|error {

        // Validate ID
        if id <= 0 {
            return createErrorResponse(
                400,
                "Bad Request",
                "Opportunity ID must be greater than zero."
            );
        }

        sql:ExecutionResult result = check dbClient->execute(
            `DELETE FROM Opportunities WHERE id = ${id}`
        );

        if result.affectedRowCount is int && result.affectedRowCount > 0 {
            return {
                message: "Opportunity deleted successfully!",
                id: id
            };
        }

        return createErrorResponse(
            404,
            "Not Found",
            "Opportunity not found."
        );
    }

    // DATABASE CONNECTION CHECK
    resource function get db_check() returns json {
        ConnectionStatus|sql:Error result =
            dbClient->queryRow(
                `SELECT 1 AS connection_status`,
                ConnectionStatus
            );

        if result is sql:Error {
            return {
                connected: false
            };
        }

        return {
            connected: true,
            result: result.connection_status
        };
    }

    // CREATE opportunity
    resource function post .(
        @http:Payload Opportunity newOpportunity
    ) returns json|http:Response|error {

        // Validate input fields
        if newOpportunity.title.trim().length() == 0 ||
            newOpportunity.company.trim().length() == 0 ||
            newOpportunity.category.trim().length() == 0 ||
            newOpportunity.location.trim().length() == 0 {

            return createErrorResponse(
                400,
                "Bad Request",
                "All opportunity fields are required."
            );
        }

        int generatedId = check dbClient->queryRow(
            `INSERT INTO Opportunities
                (title, company, category, location, created_at)
             OUTPUT INSERTED.id
             VALUES
                (${newOpportunity.title}, ${newOpportunity.company},
                 ${newOpportunity.category}, ${newOpportunity.location},
                 SYSDATETIME())`,
            int
        );

        Opportunity createdOpportunity = {
            id: generatedId,
            title: newOpportunity.title,
            company: newOpportunity.company,
            category: newOpportunity.category,
            location: newOpportunity.location
        };

        return {
            message: "Opportunity added successfully!",
            opportunity: createdOpportunity
        };
    }

    // GET opportunity by ID
    resource function get [int id]()
        returns Opportunity|http:Response|error {

        // Validate ID
        if id <= 0 {
            return createErrorResponse(
                400,
                "Bad Request",
                "Opportunity ID must be greater than zero."
            );
        }

        Opportunity|sql:Error result = dbClient->queryRow(
            `SELECT id, title, company, category, location
             FROM Opportunities
             WHERE id = ${id}`,
            Opportunity
        );

        if result is sql:NoRowsError {
            return createErrorResponse(
                404,
                "Not Found",
                "Opportunity not found."
            );
        }

        if result is sql:Error {
            return result;
        }

        return result;
    }

    // GET all opportunities
    resource function get .() returns Opportunity[]|error {
        stream<Opportunity, sql:Error?> resultStream =
            dbClient->query(
                `SELECT id, title, company, category, location
                 FROM Opportunities`
            );

        Opportunity[] results = [];

        check from Opportunity opportunity in resultStream
            do {
                results.push(opportunity);
            };

        check resultStream.close();

        return results;
    }
}
