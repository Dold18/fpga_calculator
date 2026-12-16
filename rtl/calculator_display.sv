`timescale 1ns / 1ps

module calculator_display #(
      parameter int ShowCycles = 12500,
      parameter int BlankCycles = 20,
      parameter int SetupCycles = 20
 )(
      input logic clk,
      input logic reset_n,
      input logic signed [10:0] display_value,
      input logic [1:0] display_status,
      output logic [3:0] anodes,
      output logic [7:0] segments
 );
      localparam logic [3:0] BLANK_CHAR = 4'hA;
      localparam logic [3:0] MINUS_CHAR = 4'hB;
      localparam logic [3:0] E_CHAR     = 4'hC;
      localparam logic [3:0] R_CHAR     = 4'hD;
      localparam int CounterWidth =
          $clog2(ShowCycles + BlankCycles + SetupCycles + 1);
      typedef enum logic [1:0] {
           BLANK,
           SET_SEGMENTS,
           ENABLE_DIGIT
      } state_t;
      state_t state, next_state;
      logic [CounterWidth-1:0] timer;
      logic [1:0] digit_index;
      logic [3:0] character_reg;
      logic [3:0] characters [0:3];
      logic [3:0] selected_character;
      logic [11:0] magnitude;
      // Segment order: DP, G, F, E, D, C, B, A
      // Active-low segment encoding.
      function automatic logic [7:0] segment_pattern(
          input logic [3:0] character
      );
           case (character)
               4'd0: segment_pattern = 8'hC0;
               4'd1: segment_pattern = 8'hF9;
               4'd2: segment_pattern = 8'hA4;
               4'd3: segment_pattern = 8'hB0;
               4'd4: segment_pattern = 8'h99;
               4'd5: segment_pattern = 8'h92;
               4'd6: segment_pattern = 8'h82;
               4'd7: segment_pattern = 8'hF8;
               4'd8: segment_pattern = 8'h80;
               4'd9: segment_pattern = 8'h90;
               MINUS_CHAR: segment_pattern = 8'hBF;
               E_CHAR:     segment_pattern = 8'h86;
               R_CHAR:     segment_pattern = 8'hAF;
               default: segment_pattern = 8'hFF;
           endcase
      endfunction
      // Convert the signed binary input into decimal digits.
      always_comb begin
           if (display_value < 0)
               magnitude =
                   -$signed({display_value[10], display_value});
           else
               magnitude =
                   $unsigned({1'b0, display_value});
           // Ones digit
           characters[0] = magnitude % 12'd10;
           // Tens digit
           characters[1] = (magnitude >= 12'd10)
               ? (magnitude / 12'd10) % 12'd10
               : BLANK_CHAR;
           // Hundreds digit
           characters[2] = (magnitude >= 12'd100)
               ? magnitude / 12'd100
               : BLANK_CHAR;
           // Sign digit
           characters[3] = (display_value < 0)
               ? MINUS_CHAR
               : BLANK_CHAR;
           // Display Err for invalid results.
           if (display_status != 2'b00 ||
               magnitude > 12'd999) begin
               characters[0] = R_CHAR;
               characters[1] = R_CHAR;
               characters[2] = E_CHAR;
               characters[3] = BLANK_CHAR;
            end
            selected_character = characters[digit_index];
      end
      // Next-state logic
      always_comb begin
            next_state = state;
            case (state)
                  BLANK: begin
                      if (timer == BlankCycles - 1)
                          next_state = SET_SEGMENTS;
                  end
                  SET_SEGMENTS: begin
                      if (timer == SetupCycles - 1)
                          next_state = ENABLE_DIGIT;
                  end
                  ENABLE_DIGIT: begin
                      if (timer == ShowCycles - 1)
                          next_state = BLANK;
                  end
                  default: next_state = BLANK;
            endcase
      end
      // State register, timer and digit selection
      always_ff @(posedge clk) begin
            if (!reset_n) begin
                  state <= BLANK;
                  timer <= '0;
                  digit_index <= 2'd0;
                  character_reg <= BLANK_CHAR;
            end else begin
                  state <= next_state;
                  if (state != next_state)
                      timer <= '0;
                  else
                      timer <= timer + 1'b1;
                  if (state == BLANK &&
                      next_state == SET_SEGMENTS)
                        character_reg <= selected_character;
                  if (state == ENABLE_DIGIT &&
                      next_state == BLANK)
                        digit_index <= digit_index + 2'd1;
            end
      end
      // Active-low display outputs
      always_comb begin
            anodes = 4'b1111;
            segments = 8'hFF;
            case (state)
                  SET_SEGMENTS: begin
                        segments = segment_pattern(character_reg);
                  end
                  ENABLE_DIGIT: begin
                        segments = segment_pattern(character_reg);
                        anodes = ~(4'b0001 << digit_index);
                  end
                default: ;
            endcase
      end
 endmodule
